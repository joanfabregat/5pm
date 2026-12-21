import Combine
import FivePMCore
import Foundation
import WatchConnectivity

/// Keeps the settings the same in the iPhone app and in the Watch app, when there are both: each side sends its
/// settings at launch and after a change, and the newest change wins. Neither needs the other to work.
@MainActor
final class WatchLink: NSObject {
    private let settings: SettingsStore
    private var subscriptions: Set<AnyCancellable> = []
    /// What the other side already has.
    private var lastSent: SyncedSettings?
    private nonisolated static let phoneNotifiesKey = "phoneNotifies"
    private nonisolated static let firstWeekdayKey = "firstWeekday"
    /// Called after each message, once its settings are in.
    var onReceive: () -> Void = {}
    #if os(iOS)
    /// Whether the iPhone may show notifications. The system passes them on to the Watch, which then sends none itself.
    /// Nil until it is known.
    var phoneNotifies: Bool? {
        didSet { if phoneNotifies != oldValue { sendAgain() } }
    }
    #else
    /// Whether the iPhone app sends the notifications, as far as it has said.
    var phoneNotifies: Bool {
        let session = WCSession.default
        // The iPhone app may be gone since. Before the session is active, nobody knows.
        if session.activationState == .activated, !session.isCompanionAppInstalled { return false }
        return UserDefaults.standard.bool(forKey: Self.phoneNotifiesKey)
    }
    #endif

    #if os(watchOS)
    private static let isWatch = true
    #else
    private static let isWatch = false
    #endif

    init(settings: SettingsStore) { self.settings = settings }

    func start() {
        guard WCSession.isSupported() else { return }  // An iPad has no Watch.
        WCSession.default.delegate = self
        WCSession.default.activate()
        // Wait until the values have changed.
        settings.objectWillChange.receive(on: DispatchQueue.main)
            .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
            .sink { [weak self] in self?.send() }
            .store(in: &subscriptions)
    }

    var hasCounterpart: Bool {
        let session = WCSession.default
        guard session.activationState == .activated else { return false }
        #if os(watchOS)
        return session.isCompanionAppInstalled
        #else
        return session.isPaired && session.isWatchAppInstalled
        #endif
    }

    private func send() {
        let session = WCSession.default
        let current = settings.synced
        guard hasCounterpart, current != lastSent, let data = try? JSONEncoder().encode(current) else { return }
        // The system drops a message that equals the one before, so the time of sending makes each one different.
        var message: [String: Any] = ["settings": data, "changedAt": settings.syncedChangedAt, "sentAt": Date.now]
        #if os(iOS)
        message[Self.phoneNotifiesKey] = phoneNotifies
        // watchOS doesn't get the iPhone's First Day of Week setting.
        message[Self.firstWeekdayKey] = Calendar.current.firstWeekday
        #endif
        // Waits for the other side, which gets only the newest one.
        guard (try? session.updateApplicationContext(message)) != nil else { return }
        #if os(watchOS)
        // Wakes the iPhone app, so that its widgets and notifications change at once.
        if session.isReachable { session.sendMessage(message, replyHandler: nil, errorHandler: { @Sendable _ in }) }
        #else
        // Wakes the Watch app, so that a complication on the watch face changes at once. The system allows 50 a day.
        if session.isComplicationEnabled { session.transferCurrentComplicationUserInfo(message) }
        #endif
        lastSent = current
    }

    /// The other app may be new, or behind.
    private func sendAgain() {
        lastSent = nil
        send()
    }

    private func receive(_ remote: SyncedSettings, changedAt: Date) {
        switch SyncedSettings.decideBetweenPair(
            remote: remote, remoteChangedAt: changedAt, local: settings.synced,
            localChangedAt: settings.syncedChangedAt, onWatch: Self.isWatch)
        {
        case .apply:
            settings.apply(remote, changedAt: changedAt)
            // No need to send them back.
            lastSent = settings.synced
            // For the devices that only iCloud reaches.
            settings.syncedChanges.send()
        case .send: sendAgain()
        case .nothing: break
        }
    }

    private nonisolated func receive(message: [String: Any]) {
        let remote = (message["settings"] as? Data).flatMap { try? JSONDecoder().decode(SyncedSettings.self, from: $0) }
        let changedAt = message["changedAt"] as? Date
        #if os(watchOS)
        if let phoneNotifies = message[Self.phoneNotifiesKey] as? Bool {
            UserDefaults.standard.set(phoneNotifies, forKey: Self.phoneNotifiesKey)
        }
        if let first = message[Self.firstWeekdayKey] as? Int {
            UserDefaults.standard.set(first, forKey: Calendar.phoneFirstWeekdayKey)
        }
        #endif
        Task { @MainActor in
            if let remote, let changedAt { receive(remote, changedAt: changedAt) }
            onReceive()
        }
    }
}

extension WatchLink: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: (any Error)?
    ) {
        // What came while the app was closed, before sending anything.
        receive(message: session.receivedApplicationContext)
        Task { @MainActor in sendAgain() }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) {
        receive(message: context)
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        receive(message: userInfo)
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        receive(message: message)
    }

    #if os(watchOS)
    nonisolated func sessionCompanionAppInstalledDidChange(_ session: WCSession) {
        Task { @MainActor in
            sendAgain()
            onReceive()
        }
    }
    #else
    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in sendAgain() }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    /// The user switched to another Watch.
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }
    #endif
}
