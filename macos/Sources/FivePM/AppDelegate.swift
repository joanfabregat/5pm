import AppKit
import Combine
import FivePMCore
import WidgetKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings: SettingsStore = {
        LegacySettings.importOnFirstLaunch()
        return SettingsStore()
    }()
    private let navigation = Navigation()
    private let updater = Updater()
    private var mainWindow: MainWindow?
    private var menuBar: MenuBarController?
    private var subscriptions: Set<AnyCancellable> = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        SpaceGrotesk.register()
        NSApp.mainMenu = makeMainMenu()
        updater.start()

        let window = MainWindow(
            defaults: settings.defaults,
            rootView: MainView(settings: settings, navigation: navigation, updater: updater)
        )
        window.delegate = self
        mainWindow = window
        settings.$alwaysOnTop
            .sink { window.level = $0 ? .floating : .normal }
            .store(in: &subscriptions)
        // @Published fires before the value is stored, so let the store write it first.
        settings.$target.removeDuplicates().dropFirst().receive(on: DispatchQueue.main)
            .sink { _ in WidgetCenter.shared.reloadAllTimelines() }
            .store(in: &subscriptions)

        menuBar = MenuBarController(settings: settings) { [weak self] in self?.showMainWindow() }
        showMainWindow()
        trackLaunch()
    }

    func showMainWindow() {
        mainWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    @objc func showSettings(_ sender: Any?) {
        navigation.showsSettings = true
        showMainWindow()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showMainWindow()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        !settings.showInMenuBar
    }

    /// Counts launches of released versions; development builds are 0.0.0.
    private func trackLaunch() {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        guard let version, version != "0.0.0" else { return }
        let url = URL(string: "https://umami.ffinfra.com/p/AGbhDKfG6?t=\(Int(Date.now.timeIntervalSince1970 * 1000))")!
        URLSession.shared.dataTask(with: URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)).resume()
    }
}

extension AppDelegate: NSWindowDelegate {
    func windowDidMove(_ notification: Notification) { mainWindow?.saveFrame() }
    func windowDidResize(_ notification: Notification) { mainWindow?.saveFrame() }
    func windowWillClose(_ notification: Notification) { navigation.showsSettings = false }
}
