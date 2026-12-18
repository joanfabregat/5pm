import Combine
import FivePMCore
import FivePMKit
import SwiftUI
import WidgetKit

@main
struct FivePMApp: App {
    @StateObject private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(Welcome.key) private var needsWelcome = false

    var body: some Scene {
        WindowGroup {
            if needsWelcome {
                WelcomeScreen(settings: model.settings) { withAnimation { needsWelcome = false } }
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
/// line with them.
@MainActor
final class AppModel: ObservableObject {
    let settings: SettingsStore
    let cloud: CloudSync
    let notifier: Notifier
    let liveActivities: LiveActivities
    let watchLink: WatchLink
    private var subscriptions: Set<AnyCancellable> = []

    init() {
        SpaceGrotesk.register()
        settings = SettingsStore()
        Welcome.prepare(settings: settings)
        cloud = CloudSync(settings: settings)
        notifier = Notifier(settings: settings)
        liveActivities = LiveActivities(settings: settings)
        watchLink = WatchLink(settings: settings)
        notifier.start()
        cloud.start()
        liveActivities.start()
        watchLink.start()
        // @Published fires before the value is stored, so let the store write it first. The widgets read it from
        // the app group, also when another device changed it.
        settings.$target.combineLatest(settings.$dayStart, settings.$countsOvertime)
            .removeDuplicates { $0 == $1 }
            .dropFirst()
            .map { _ in }
            .merge(with: NotificationCenter.default
                .publisher(for: NSLocale.currentLocaleDidChangeNotification).map { _ in })
            .receive(on: DispatchQueue.main)
            .sink { WidgetCenter.shared.reloadAllTimelines() }
            .store(in: &subscriptions)
    }

    /// The user may have allowed notifications in Settings meanwhile, and a push from iCloud may have been lost.
    /// The Live Activity can only start while the app is open.
    func becameActive() {
        notifier.retryIfBlocked()
        cloud.fetch()
        liveActivities.refresh()
    }
}
