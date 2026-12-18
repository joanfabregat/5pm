import Combine
import FivePMCore
import Foundation
import WatchConnectivity

/// Sends the settings to the Watch app, when there is one: at launch and after each change.
@MainActor
final class WatchLink: NSObject {
    private let settings: SettingsStore
    private var subscriptions: Set<AnyCancellable> = []
    private var lastSent: WatchSettings?

    init(settings: SettingsStore) { self.settings = settings }

    func start() {
        guard WCSession.isSupported() else { return }  // An iPad has no Watch.
        WCSession.default.delegate = self
        WCSession.default.activate()
        // Wait until the values have changed.
        settings.objectWillChange.receive(on: DispatchQueue.main)
            .merge(with: NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification).map { _ in })
            .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
            .sink { [weak self] in self?.send() }
            .store(in: &subscriptions)
    }

    private func send() {
        let session = WCSession.default
        guard session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else { return }
        let defaults = UserDefaults.standard
        let current = WatchSettings(
            settings: settings.synced,
            design: defaults.string(forKey: ScreenDesign.key).flatMap(ScreenDesign.init) ?? .arc,
            theme: defaults.string(forKey: SkyTheme.key).flatMap(SkyTheme.init) ?? .ember)
        guard current != lastSent, let message = try? current.message(sentAt: .now) else { return }
        // Waits for the Watch, which gets only the newest one.
        guard (try? session.updateApplicationContext(message)) != nil else { return }
        // Wakes the Watch app, so that a complication on the watch face changes at once. The system allows 50 a day.
        if session.isComplicationEnabled, current.settings != lastSent?.settings {
            session.transferCurrentComplicationUserInfo(message)
        }
        lastSent = current
    }

    /// The Watch app may be new, or on another Watch.
    private func sendAgain() {
        lastSent = nil
        send()
    }
}

extension WatchLink: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: (any Error)?
    ) {
        Task { @MainActor in sendAgain() }
    }

    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in sendAgain() }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    /// The user switched to another Watch.
    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }
}
