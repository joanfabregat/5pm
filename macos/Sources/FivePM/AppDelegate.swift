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
    private let updater = Updater()
    private var mainWindow: MainWindow?
    private lazy var notifier = Notifier(settings: settings)
    private lazy var settingsWindow = SettingsWindow(settings: settings, updater: updater, notifier: notifier)
    private var menuBar: MenuBarController?
    private var subscriptions: Set<AnyCancellable> = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        SpaceGrotesk.register()
        NSApp.mainMenu = makeMainMenu()
        updater.start()
        notifier.start()

        let window = MainWindow(
            defaults: settings.defaults,
            rootView: MainView(settings: settings, updater: updater) { [weak self] in self?.showSettings(nil) }
        )
        window.delegate = self
        mainWindow = window
        settings.$alwaysOnTop
            .sink { [weak self] onTop in
                window.staysOnTop = onTop
                self?.settingsWindow.level = window.level  // Otherwise it could open behind the main window.
            }
            .store(in: &subscriptions)
        // @Published fires before the value is stored, so let the store write it first.
        settings.$target.combineLatest(settings.$dayStart, settings.$countsOvertime)
            .removeDuplicates { $0 == $1 }
            .dropFirst()
            .map { _ in }
            .merge(with: NotificationCenter.default
                .publisher(for: NSLocale.currentLocaleDidChangeNotification).map { _ in })
            .receive(on: DispatchQueue.main)
            .sink { WidgetCenter.shared.reloadAllTimelines() }
            .store(in: &subscriptions)

        menuBar = MenuBarController(
            settings: settings,
            openWindow: { [weak self] in self?.showMainWindow(nil) },
            openSettings: { [weak self] in self?.showSettings(nil) })
        settings.$mode.removeDuplicates().sink { [weak self] in self?.apply($0) }.store(in: &subscriptions)
        NSApp.activate()
        trackLaunch()
    }

    private func apply(_ mode: AppMode) {
        let wasActive = NSApp.isActive
        NSApp.setActivationPolicy(mode == .window ? .regular : .accessory)
        if mode == .window { mainWindow?.makeKeyAndOrderFront(nil) } else { mainWindow?.close() }
        // The mode is chosen in the settings window, so keep that in front.
        if settingsWindow.isVisible { settingsWindow.makeKeyAndOrderFront(nil) }
        // Changing the policy deactivates the app, which would send its windows behind others.
        if wasActive { DispatchQueue.main.async { NSApp.activate() } }
    }

    @objc func showMainWindow(_ sender: Any?) {
        mainWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    @objc func showSettings(_ sender: Any?) {
        if !settingsWindow.isVisible { settingsWindow.center() }
        settingsWindow.makeKeyAndOrderFront(nil)
        NSApp.activate()
    }

    func applicationDidBecomeActive(_ notification: Notification) { notifier.retryIfBlocked() }

    /// Runs when the app is opened again. In menu bar mode the settings are the only window, and a way back
    /// when the menu bar has no room for the timer.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        settings.mode == .window ? showMainWindow(nil) : showSettings(nil)
        return false
    }

    /// Counts launches of released versions; development builds are 0.0.0.
    private func trackLaunch() {
        guard Bundle.main.shortVersion != "0.0.0" else { return }
        let url = URL(string: "https://umami.ffinfra.com/p/AGbhDKfG6?t=\(Int(Date.now.timeIntervalSince1970 * 1000))")!
        URLSession.shared.dataTask(with: URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)).resume()
    }
}

extension AppDelegate: NSWindowDelegate {
    func windowDidMove(_ notification: Notification) { mainWindow?.saveFrame() }
    func windowDidResize(_ notification: Notification) { mainWindow?.saveFrame() }
}
