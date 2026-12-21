import Combine
import FivePMCore
import FivePMKit
import SwiftUI

@main
struct FivePMApp: App {
    @UIApplicationDelegateAdaptor private var model: AppModel
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(Welcome.key) private var needsWelcome = false

    var body: some Scene {
        WindowGroup {
            if needsWelcome {
                WelcomeScreen(settings: model.settings, notifier: model.notifier, cloud: model.cloud) {
                    withAnimation { needsWelcome = false }
                }
            } else {
                CountdownScreen(settings: model.settings, notifier: model.notifier, cloud: model.cloud)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.becameActive() }
        }
    }
}

/// What lives as long as the app: the settings, and what keeps iCloud, the notifications and the widgets in
/// line with them. It is the app's delegate so that it also runs when the system opens the app in the background, for
/// a change from the Watch or from iCloud.
@MainActor
final class AppModel: NSObject, ObservableObject, UIApplicationDelegate {
    let settings: SettingsStore
    let cloud: CloudSync
    let notifier: Notifier
    let liveActivities: LiveActivities
    let watchLink: WatchLink
    private var subscriptions: Set<AnyCancellable> = []

    override init() {
        SpaceGrotesk.register()
        settings = SettingsStore()
        Welcome.prepare(settings: settings)
        cloud = CloudSync(settings: settings)
        notifier = Notifier(settings: settings)
        // The welcome says when the system will ask.
        notifier.defersPermission = UserDefaults.standard.bool(forKey: Welcome.key)
        liveActivities = LiveActivities(settings: settings)
        watchLink = WatchLink(settings: settings)
        super.init()
    }

    func application(
        _ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        notifier.start()
        cloud.start()
        liveActivities.start()
        // The first value comes before the system has been asked. The Watch sends its own notifications when this
        // iPhone has none on: each device keeps its own.
        notifier.$permission.dropFirst()
            .combineLatest(settings.objectWillChange.prepend(()).receive(on: DispatchQueue.main))
            .sink { [watchLink, settings] permission, _ in
                watchLink.phoneNotifies = permission == .allowed && !settings.reminders.isEmpty
            }
            .store(in: &subscriptions)
        watchLink.start()
        settings.reloadWidgetsOnChange().store(in: &subscriptions)
        return true
    }

    /// The user may have allowed notifications in Settings meanwhile, and a push from iCloud may have been lost.
    /// The Live Activity can only start while the app is open.
    func becameActive() {
        notifier.checkPermission()
        cloud.fetch()
        liveActivities.refresh()
    }
}
