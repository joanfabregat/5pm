import CloudKit
import Combine
import FivePMCore
import Foundation

/// The settings that iCloud holds, and where they come from.
public struct SavedSettings: Equatable, Sendable {
    public let settings: SyncedSettings
    public let changedAt: Date
    /// "Mac", "iPhone", "iPad" or "Apple Watch", or nil when saved by a version of 5pm before the welcome.
    public let device: String?

    init?(_ record: CKRecord) {
        guard let data = (record.encryptedValues["settings"] as String?).map({ Data($0.utf8) }),
            let settings = try? JSONDecoder().decode(SyncedSettings.self, from: data),
            let changedAt = record.encryptedValues["changedAt"] as Date?
        else { return nil }
        (self.settings, self.changedAt) = (settings, changedAt)
        device = record.encryptedValues["device"] as String?
    }

    #if DEBUG
    /// What a debug build finds when launched with `-FivePMPreviewRestore YES`, to see the welcome without iCloud.
    static var preview: SavedSettings? {
        guard UserDefaults.standard.bool(forKey: "FivePMPreviewRestore") else { return nil }
        return SavedSettings(
            settings: SyncedSettings(
                targetHour: 17, targetMinute: 15, dayStartHour: 8, dayStartMinute: 30, countsOvertime: true,
                workingDays: [2, 3, 4, 5, 6], notifiesAtTarget: true, warningMinutes: 10, menuBarIcon: "sun",
                menuBarTime: "digits", menuBarColors: false),
            changedAt: .now.addingTimeInterval(-26 * 3600), device: "Mac")
    }

    private init(settings: SyncedSettings, changedAt: Date, device: String?) {
        (self.settings, self.changedAt, self.device) = (settings, changedAt, device)
    }
    #endif

    /// "From your Mac, yesterday.", for under the settings.
    public var source: String {
        let when = changedAt.formatted(.relative(presentation: .named))
        return device.map { "From your \($0), \(when)." } ?? "Saved in iCloud \(when)."
    }
}

/// Looks in iCloud for the settings of the user's other devices, for the welcome, and shows them in the settings
/// while the user decides. Taking them turns sync on; starting fresh puts back what was there.
@MainActor
public final class WelcomeRestore: ObservableObject {
    public enum State: Equatable {
        case looking
        case found(SavedSettings)
        case nothing
    }

    @Published public private(set) var state = State.looking
    private let settings: SettingsStore
    private let cloud: CloudSync
    private var before: (settings: SyncedSettings, changedAt: Date)?
    private var task: Task<Void, Never>?

    public init(settings: SettingsStore, cloud: CloudSync) {
        (self.settings, self.cloud) = (settings, cloud)
    }

    public var found: SavedSettings? {
        if case .found(let saved) = state { saved } else { nil }
    }

    /// Looks once. Settings found after the user has changed one are left alone.
    public func look() {
        guard state == .looking, task == nil else { return }
        #if DEBUG
        if let preview = SavedSettings.preview {
            return show(preview)
        }
        #endif
        guard CloudSync.isAvailable, !settings.syncsWithICloud else { return state = .nothing }
        let untouched = settings.synced
        task = Task {
            let saved = await CloudSync.saved()
            guard state == .looking else { return }
            guard let saved, settings.synced == untouched else { return state = .nothing }
            show(saved)
        }
    }

    private func show(_ saved: SavedSettings) {
        before = (settings.synced, settings.syncedChangedAt)
        settings.apply(saved.settings, changedAt: saved.changedAt)
        state = .found(saved)
    }

    /// The user went on without waiting: what comes later is left alone.
    public func stopLooking() {
        if state == .looking { state = .nothing }
    }

    /// Keeps the settings from iCloud, and any change made to them since, and syncs from now on.
    public func accept() {
        guard found != nil else { return }
        #if DEBUG
        // The preview only shows the welcome: it never turns sync on.
        if SavedSettings.preview != nil { return }
        #endif
        cloud.turnOnWithRestoredSettings()
    }

    /// Puts back the settings that were there before, without sync.
    public func startFresh() {
        // Taken already, and the user came back: sync goes off first, so that iCloud keeps the other devices'
        // settings.
        if settings.syncsWithICloud { settings.syncsWithICloud = false }
        if let before { settings.apply(before.settings, changedAt: before.changedAt) }
        before = nil
        state = .nothing
    }
}
