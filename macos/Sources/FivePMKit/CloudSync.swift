import CloudKit
import Combine
import FivePMCore
import Security

/// Keeps the synced settings in the user's private iCloud database: one record, encrypted, with the newest change
/// winning. Turning sync off deletes nothing.
@MainActor
public final class CloudSync: ObservableObject, CKSyncEngineDelegate {
    /// What went wrong, in words for the user.
    @Published public private(set) var problem: String?
    /// When this device was last in step with iCloud: it fetched the other devices' changes with nothing of its own
    /// left to send, or iCloud saved its own. Not while iCloud refuses a change, so that "Last synced just now"
    /// never sits under "iCloud sync failed".
    @Published public private(set) var lastSynced: Date?
    /// Whether a sync that the user asked for is under way.
    @Published public private(set) var isSyncing = false

    private let settings: SettingsStore
    private var engine: CKSyncEngine?
    private var catchingUp: Task<Void, Never>?
    /// The engine takes changes off its list while it sends them, so one added then would never be sent.
    private var isSending = false
    private var sendsAgain = false
    private var subscriptions: Set<AnyCancellable> = []

    private static let zone = CKRecordZone.ID(zoneName: "Settings")
    private static let recordID = CKRecord.ID(recordName: "settings", zoneID: zone)
    private static let recordType = "Settings"

    /// The app's iCloud container, or nil in a build without Apple's permission to use iCloud.
    /// CloudKit quits such an app when it asks for one. On iOS the permission cannot be read, so builds must be
    /// signed: Xcode does that, even for the Simulator, but a Simulator build with signing turned off crashes once
    /// sync is on.
    private static let container: String? = {
        #if os(macOS)
        let key = "com.apple.developer.icloud-container-identifiers" as CFString
        guard let task = SecTaskCreateFromSelf(nil) else { return nil }
        return (SecTaskCopyValueForEntitlement(task, key, nil) as? [String])?.first
        #else
        return "iCloud.com.joanfabregat.5pm"
        #endif
    }()
    public static var isAvailable: Bool { container != nil }

    // What this device keeps between launches, next to the settings.
    private var defaults: UserDefaults { settings.defaults }
    /// Whether this device has read iCloud since sync was turned on.
    private var hasJoined: Bool {
        get { defaults.bool(forKey: "cloudJoined") }
        set { defaults.set(newValue, forKey: "cloudJoined") }
    }
    /// Whether iCloud refused a change. CloudKit only tries again by itself after some errors, such as a lost
    /// connection, but not when the storage is full.
    private var hasUnsentChange: Bool {
        get { defaults.bool(forKey: "cloudUnsent") }
        set { defaults.set(newValue, forKey: "cloudUnsent") }
    }
    /// The record as iCloud last had it, without the settings: CloudKit needs it to replace the record.
    private var savedRecord: CKRecord? {
        get { defaults.data(forKey: "cloudRecord").flatMap(Self.decode) }
        set { defaults.set(newValue.map(Self.encode), forKey: "cloudRecord") }
    }

    /// Whether this device, as it joins, keeps the newer settings, instead of iCloud's. Set when the user took
    /// iCloud's settings in the welcome and may have changed them since.
    private var joinsByDate: Bool {
        get { defaults.bool(forKey: "cloudJoinsByDate") }
        set { defaults.set(newValue, forKey: "cloudJoinsByDate") }
    }

    /// Whether the record carries this device's name. Turned off until the next launch when iCloud refuses the
    /// record, as it does when the field is missing from the production schema: the name is only for the welcome,
    /// and the settings matter more.
    private var sendsDeviceName = true

    public init(settings: SettingsStore) {
        self.settings = settings
        lastSynced = settings.defaults.object(forKey: "cloudLastSync") as? Date
    }

    /// Fetches the other devices' changes and sends this device's, now, for "Sync now".
    public func syncNow() {
        guard let engine, catchingUp == nil, !isSyncing else { return }
        isSyncing = true
        Task { [weak self] in
            do {
                try await engine.fetchChanges()
                try await engine.sendChanges()
                if let self, self.engine === engine { fetched() }
            } catch {
                if let self, self.engine === engine { report(error) }
            }
            self?.isSyncing = false
        }
    }

    private func reached() {
        lastSynced = .now
        defaults.set(lastSynced, forKey: "cloudLastSync")
    }

    /// Turns sync on with settings that the user took from iCloud and may have changed since: the newer settings
    /// win, and not iCloud's, as they would for a device that joins.
    public func turnOnWithRestoredSettings() {
        joinsByDate = true
        settings.syncsWithICloud = true
    }

    /// What iCloud holds, read without turning sync on. Nil when it holds nothing, can't be reached, or takes longer
    /// than `timeout`.
    public static func saved(timeout: Duration = .seconds(6)) async -> SavedSettings? {
        guard let container else { return nil }
        let database = CKContainer(identifier: container).privateCloudDatabase
        let id = recordID
        return await withTaskGroup(of: SavedSettings?.self) { group in
            group.addTask {
                guard let record = try? await database.record(for: id) else { return nil }
                return SavedSettings(record)
            }
            group.addTask {
                try? await Task.sleep(for: timeout)
                return nil
            }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first
        }
    }

    public func start() {
        guard Self.isAvailable else { return }
        settings.$syncsWithICloud.removeDuplicates()
            .sink { [weak self] isOn in DispatchQueue.main.async { self?.update(isOn) } }
            .store(in: &subscriptions)
        settings.syncedChanges.sink { [weak self] in self?.send() }.store(in: &subscriptions)
    }

    /// Looks for changes now. Other devices' changes are normally announced, but an announcement can get lost.
    public func fetch() {
        guard let engine, catchingUp == nil else { return }
        Task { [weak self] in
            do {
                try await engine.fetchChanges()
                if let self, self.engine === engine { fetched() }
            } catch {
                // Sync may have been turned off meanwhile.
                if let self, self.engine === engine { report(error) }
            }
        }
    }

    /// A fetch got through, so a connection problem is over. A change that iCloud refused is sent again, and its
    /// problem stays on show until it is saved.
    private func fetched() {
        if hasUnsentChange {
            send()
            return
        }
        problem = nil
        // A change still waiting may yet be refused: its save says when this device is in step.
        if engine?.state.pendingRecordZoneChanges.isEmpty ?? true { reached() }
    }

    private func update(_ isOn: Bool) {
        if isOn, engine == nil, let container = Self.container {
            problem = nil
            let state = defaults.data(forKey: "cloudEngine").flatMap {
                try? JSONDecoder().decode(CKSyncEngine.State.Serialization.self, from: $0)
            }
            let database = CKContainer(identifier: container).privateCloudDatabase
            let engine = CKSyncEngine(.init(database: database, stateSerialization: state, delegate: self))
            self.engine = engine
            // Other devices announce changes by push.
            Device.registerForRemoteNotifications()
            if !hasJoined { join(engine) }
        } else if !isOn, engine != nil {
            stop()
            problem = nil
        }
    }

    private func stop() {
        catchingUp?.cancel()
        catchingUp = nil
        engine = nil
        isSending = false
        sendsAgain = false
        isSyncing = false
        lastSynced = nil
        // The next time sync is turned on, this device joins again: iCloud may have changed meanwhile.
        for key in ["cloudEngine", "cloudJoined", "cloudRecord", "cloudUnsent", "cloudJoinsByDate", "cloudLastSync"] {
            defaults.removeObject(forKey: key)
        }
    }

    /// Reads iCloud before sending anything, so that a device that joins takes the settings the others use.
    private func join(_ engine: CKSyncEngine) {
        engine.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: Self.zone))])
        catchingUp = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    try await engine.fetchChanges()
                    guard let self, !Task.isCancelled, self.engine === engine else { return }
                    catchingUp = nil
                    problem = nil
                    hasJoined = true
                    reached()
                    joinsByDate = false
                    // Nothing in iCloud yet: this device's settings are the first.
                    if savedRecord == nil { send() }
                    return
                } catch {
                    if Task.isCancelled { return }
                    self?.report(error)
                    try? await Task.sleep(for: .seconds(60))
                }
            }
        }
    }

    private func send() {
        guard let engine, hasJoined else { return }
        if isSending {
            sendsAgain = true
            return
        }
        engine.state.add(pendingRecordZoneChanges: [.saveRecord(Self.recordID)])
    }

    /// Takes the settings of another device, or sends this device's when they are newer.
    private func receive(_ record: CKRecord) {
        guard record.recordID == Self.recordID else { return }
        savedRecord = record
        guard let saved = SavedSettings(record) else { return }
        switch SyncedSettings.decide(
            remote: saved.settings, remoteChangedAt: saved.changedAt, local: settings.synced,
            localChangedAt: settings.syncedChangedAt, joining: !hasJoined && !joinsByDate)
        {
        case .apply: settings.apply(saved.settings, changedAt: saved.changedAt)
        case .send: send()
        case .nothing: break
        }
    }

    // MARK: CKSyncEngineDelegate

    public func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
        // An engine that was stopped may still have something to say.
        guard syncEngine === engine else { return }
        switch event {
        case .stateUpdate(let event):
            defaults.set(try? JSONEncoder().encode(event.stateSerialization), forKey: "cloudEngine")
        case .accountChange(let event):
            switch event.changeType {
            case .signIn: problem = nil
            case .signOut, .switchAccounts:
                // The settings of one account must not end up in another.
                turnOff("Sync was turned off, because this \(Device.name)’s iCloud account changed.")
            @unknown default: break
            }
        case .fetchedDatabaseChanges(let event):
            // The app never deletes its zone, so the user did, for example in the system settings.
            if catchingUp == nil, event.deletions.contains(where: { $0.zoneID == Self.zone }) {
                turnOff("Sync was turned off, because its data was deleted from iCloud.")
            }
        case .fetchedRecordZoneChanges(let event):
            for modification in event.modifications { receive(modification.record) }
            if event.deletions.contains(where: { $0.recordID == Self.recordID }) {
                savedRecord = nil
                send()
            }
        case .sentRecordZoneChanges(let event):
            for record in event.savedRecords where record.recordID == Self.recordID { savedRecord = record }
            for failed in event.failedRecordSaves {
                switch failed.error.code {
                // Another device saved first: keep the newer settings, and send again if they are this device's.
                case .serverRecordChanged:
                    if let record = failed.error.serverRecord { receive(record) }
                case .unknownItem:
                    savedRecord = nil
                    send()
                case .zoneNotFound:
                    savedRecord = nil
                    syncEngine.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: Self.zone))])
                    send()
                case .userDeletedZone:
                    turnOff("Sync was turned off, because its data was deleted from iCloud.")
                // A schema without the device's name refuses the record ("Cannot create or modify field 'device'
                // … in production schema"): send it once more without the name. A second refusal is reported.
                case .serverRejectedRequest where sendsDeviceName, .invalidArguments where sendsDeviceName:
                    sendsDeviceName = false
                    hasUnsentChange = true
                    send()
                default:
                    hasUnsentChange = true
                    report(failed.error)
                }
            }
            if event.failedRecordSaves.isEmpty, !event.savedRecords.isEmpty {
                reached()
                hasUnsentChange = false
                problem = nil
            }
        case .sentDatabaseChanges(let event):
            if let failed = event.failedZoneSaves.first { report(failed.error) }
        case .willSendChanges: isSending = true
        case .didSendChanges:
            isSending = false
            if sendsAgain {
                sendsAgain = false
                send()
                // The engine doesn't plan another round for a change added now. Detached, because the engine may
                // not be called from its own callback.
                Task.detached { [weak self] in
                    do { try await syncEngine.sendChanges() } catch { await self?.report(error) }
                }
            }
        case .didFetchRecordZoneChanges(let event):
            // didFetchChanges also comes after a failed fetch.
            if event.error == nil { fetched() }
        default: break
        }
    }

    public func nextRecordZoneChangeBatch(
        _ context: CKSyncEngine.SendChangesContext, syncEngine: CKSyncEngine
    ) async -> CKSyncEngine.RecordZoneChangeBatch? {
        guard syncEngine === engine else { return nil }
        let pending = syncEngine.state.pendingRecordZoneChanges.filter { context.options.scope.contains($0) }
        guard !pending.isEmpty else { return nil }
        let record = savedRecord ?? CKRecord(recordType: Self.recordType, recordID: Self.recordID)
        // Encrypted: not even Apple can read them.
        record.encryptedValues["settings"] = String(decoding: try! JSONEncoder().encode(settings.synced), as: UTF8.self)
        record.encryptedValues["changedAt"] = settings.syncedChangedAt
        // For the welcome of a new device: "From your Mac". Left out, not cleared, when iCloud refused it: clearing
        // would touch the field too.
        if sendsDeviceName { record.encryptedValues["device"] = Device.name }
        return await CKSyncEngine.RecordZoneChangeBatch(pendingChanges: pending) { _ in record }
    }

    private func turnOff(_ reason: String) {
        settings.syncsWithICloud = false
        stop()
        problem = reason
    }

    private func report(_ error: any Error) {
        switch (error as? CKError)?.code {
        case .notAuthenticated: problem = "Sign in to iCloud in \(Device.settingsApp)"
        case .accountTemporarilyUnavailable: problem = "iCloud needs your attention in \(Device.settingsApp)"
        case .networkFailure, .networkUnavailable: problem = "Waiting for a connection"
        case .serviceUnavailable, .requestRateLimited, .zoneBusy: problem = "iCloud is busy. Trying again soon"
        case .quotaExceeded: problem = "Your iCloud storage is full"
        case .operationCancelled, .batchRequestFailed: break
        default: problem = "iCloud sync failed: \(error.localizedDescription)"
        }
    }

    private static func encode(_ record: CKRecord) -> Data {
        let coder = NSKeyedArchiver(requiringSecureCoding: true)
        record.encodeSystemFields(with: coder)
        return coder.encodedData
    }

    private static func decode(_ data: Data) -> CKRecord? {
        guard let coder = try? NSKeyedUnarchiver(forReadingFrom: data) else { return nil }
        coder.requiresSecureCoding = true
        defer { coder.finishDecoding() }
        return CKRecord(coder: coder)
    }
}
