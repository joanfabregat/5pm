import FivePMCore
import SwiftUI
import WatchConnectivity
import WatchKit
import WidgetKit

@main
struct FivePMWatchApp: App {
    @WKApplicationDelegateAdaptor private var model: WatchModel

    var body: some Scene {
        WindowGroup { WatchScreen(settings: model.settings) }
    }
}

/// Takes the settings from the iPhone, for the app and its complications.
@MainActor
final class WatchModel: NSObject, ObservableObject, WKApplicationDelegate {
    let settings = SettingsStore()
    private static let sentAtKey = "settingsSentAt"
    /// The system's wake-ups for messages, to hand back once the messages are in.
    private var wakeUps: [WKWatchConnectivityRefreshBackgroundTask] = []

    override init() {
        super.init()
        SpaceGrotesk.register()
    }

    func applicationDidFinishLaunching() {
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func handle(_ backgroundTasks: Set<WKRefreshBackgroundTask>) {
        for task in backgroundTasks {
            if let task = task as? WKWatchConnectivityRefreshBackgroundTask {
                wakeUps.append(task)
            } else {
                task.setTaskCompletedWithSnapshot(false)
            }
        }
        finishWakeUps()
    }

    private func finishWakeUps() {
        guard WCSession.default.activationState == .activated, !WCSession.default.hasContentPending else { return }
        for task in wakeUps { task.setTaskCompletedWithSnapshot(true) }
        wakeUps = []
    }

    private func receive(_ new: SyncedSettings?, sentAt: Date) {
        defer { finishWakeUps() }
        // The same settings may come twice, and an older message after a newer one.
        let defaults = UserDefaults.standard
        guard let new, sentAt > defaults.object(forKey: Self.sentAtKey) as? Date ?? .distantPast else { return }
        defaults.set(sentAt, forKey: Self.sentAtKey)
        guard new != settings.synced else { return }
        settings.apply(new, changedAt: sentAt)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private nonisolated func receive(message: [String: Any]) {
        let new = WatchMessage.decode(message)
        Task { @MainActor in receive(new?.settings, sentAt: new?.sentAt ?? .distantPast) }
    }
}

extension WatchModel: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: (any Error)?
    ) {
        receive(message: session.receivedApplicationContext)
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) {
        receive(message: context)
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        receive(message: userInfo)
    }
}
