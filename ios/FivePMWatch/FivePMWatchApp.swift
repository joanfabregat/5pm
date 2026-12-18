import Combine
import FivePMCore
import FivePMKit
import SwiftUI
import WatchConnectivity
import WatchKit

@main
struct FivePMWatchApp: App {
    @WKApplicationDelegateAdaptor private var model: WatchModel

    var body: some Scene {
        WindowGroup { WatchScreen(settings: model.settings, notifier: model.notifier, cloud: model.cloud) }
    }
}

/// What lives as long as the app: the settings, and what keeps the iPhone, iCloud, the notifications and the
/// complications in line with them. The Watch app works without the iPhone app too.
@MainActor
final class WatchModel: NSObject, ObservableObject, WKApplicationDelegate {
    let settings: SettingsStore
    let cloud: CloudSync
    let notifier: Notifier
    private let link: WatchLink
    private var subscriptions: Set<AnyCancellable> = []
    private var hasStartedNotifier = false
    /// The system's wake-ups for messages, to hand back once the messages are in.
    private var wakeUps: [WKWatchConnectivityRefreshBackgroundTask] = []

    override init() {
        SpaceGrotesk.register()
        settings = SettingsStore()
        // A likelier start than every day, as on the iPhone.
        if settings.defaults.object(forKey: "workingDays") == nil {
            settings.suggest { $0.workingDays = SettingsStore.weekdays() }
        }
        cloud = CloudSync(settings: settings)
        notifier = Notifier(settings: settings)
        link = WatchLink(settings: settings)
        super.init()
    }

    func applicationDidFinishLaunching() {
        settings.reloadWidgetsOnChange().store(in: &subscriptions)
        // After the complications have been told to reload, which waits for the main queue as well.
        link.onReceive = { [weak self] in DispatchQueue.main.async { self?.received() } }
        link.start()
        cloud.start()
    }

    /// An announcement from iCloud may have been lost, and notifications allowed in Settings meanwhile.
    func applicationDidBecomeActive() {
        cloud.fetch()
        if hasStartedNotifier { notifier.checkPermission() }
    }

    /// The link is up, the iPhone app has sent something, or it was installed or removed.
    private func received() {
        notifier.isHandledElsewhere = link.phoneNotifies
        // Not before: the Watch would ask for a permission it may not need.
        if !hasStartedNotifier {
            hasStartedNotifier = true
            notifier.start()
        }
        Task {
            // Before the app is suspended again.
            await notifier.schedule()
            finishWakeUps()
        }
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
}
