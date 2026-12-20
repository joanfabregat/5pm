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
        WindowGroup { WatchRoot(model: model) }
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
    /// Whether this Watch, without 5pm on its iPhone, still needs the welcome.
    @Published private(set) var needsWelcome: Bool
    /// Whether the Watch knows if 5pm is on its iPhone. Until then, the welcome waits.
    @Published private(set) var knowsPhone = false
    /// The system's wake-ups for messages, to hand back once the messages are in.
    private var wakeUps: [WKWatchConnectivityRefreshBackgroundTask] = []

    override init() {
        SpaceGrotesk.register()
        settings = SettingsStore()
        let needsWelcome = WatchWelcomeState.prepare(settings: settings)
        self.needsWelcome = needsWelcome
        // A likelier start than every day, as on the iPhone.
        if settings.defaults.object(forKey: "workingDays") == nil {
            settings.suggest { $0.workingDays = SettingsStore.weekdays() }
        }
        cloud = CloudSync(settings: settings)
        notifier = Notifier(settings: settings)
        // The welcome says when the system will ask.
        notifier.defersPermission = needsWelcome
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
        knowsPhone = true
        // The iPhone app brings its settings: no welcome here.
        if needsWelcome, link.hasCounterpart { finishWelcome() }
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

    func finishWelcome() {
        needsWelcome = false
        UserDefaults.standard.set(false, forKey: WatchWelcomeState.key)
        notifier.defersPermission = false
    }

    /// The link didn't answer in time: go on as if there were no iPhone app.
    func stopWaitingForPhone() { knowsPhone = true }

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

/// The welcome, once the Watch knows it needs one, or the countdown.
private struct WatchRoot: View {
    @ObservedObject var model: WatchModel
    @AppStorage(SkyTheme.key) private var theme = SkyTheme.forNewUsers

    var body: some View {
        if !model.needsWelcome {
            WatchScreen(settings: model.settings, notifier: model.notifier, cloud: model.cloud)
        } else if model.knowsPhone {
            WatchWelcome(settings: model.settings, notifier: model.notifier, cloud: model.cloud) {
                withAnimation { model.finishWelcome() }
            }
        } else {
            theme.palette.sky
                .ignoresSafeArea()
                .task {
                    try? await Task.sleep(for: .seconds(3))
                    model.stopWaitingForPhone()
                }
        }
    }
}
