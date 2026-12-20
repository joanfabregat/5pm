import AppKit
import Combine
import FivePMCore
import FivePMKit
import WidgetKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings = SettingsStore()
    private lazy var cloud = CloudSync(settings: settings)
    private var mainWindow: MainWindow?
    private lazy var notifier = Notifier(settings: settings)
    private lazy var settingsWindow = SettingsWindow(
        settings: settings, notifier: notifier, cloud: cloud)
    private lazy var aboutWindow = AboutWindow()
    private var menuBar: MenuBarController?
    private var welcomeWindow: WelcomeWindow?
    private var subscriptions: Set<AnyCancellable> = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        SpaceGrotesk.register()
        NSApp.mainMenu = makeMainMenu()
        let needsWelcome = Welcome.prepare(settings: settings)
        // The welcome says when macOS will ask.
        notifier.defersPermission = needsWelcome
        notifier.start()
        cloud.start()
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)
            .sink { [weak self] _ in self?.cloud.fetch() }
            .store(in: &subscriptions)

        let window = MainWindow(
            defaults: settings.defaults,
            rootView: MainView(settings: settings) { [weak self] in self?.showSettings(nil) }
        )
        window.delegate = self
        mainWindow = window
        settings.$alwaysOnTop.combineLatest(settings.$mode)
            .sink { [weak self] onTop, mode in
                window.staysOnTop = onTop
                // Above the main window, and in menu bar mode above everything: without a Dock icon there is no
                // way back to a window that ends up behind others.
                for window in [self?.settingsWindow, self?.aboutWindow] {
                    window?.level = onTop || mode == .menuBar ? .floating : .normal
                }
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
            openSettings: { [weak self] in self?.showSettings(nil) },
            openAbout: { [weak self] in self?.showAbout(nil) })
        settings.$mode.removeDuplicates().sink { [weak self] in self?.apply($0) }.store(in: &subscriptions)
        if needsWelcome {
            showWelcome()
        } else if settings.mode == .window {
            showMainWindow(nil)
        }
    }

    private func showWelcome() {
        let window = WelcomeWindow(settings: settings, notifier: notifier, cloud: cloud) { [weak self] in
            self?.welcomeWindow?.close()
        }
        window.delegate = self
        welcomeWindow = window
        // With a Dock icon until the user has chosen.
        NSApp.setActivationPolicy(.regular)
        window.center()
        bringForward(window)
    }

    /// The welcome is done, or was closed: the app shows as the user chose, and macOS may ask for permission.
    private func finishWelcome() {
        welcomeWindow = nil
        UserDefaults.standard.set(false, forKey: Welcome.key)
        notifier.defersPermission = false
        apply(settings.mode)
        if settings.mode == .window { showMainWindow(nil) }
    }

    private func apply(_ mode: AppMode) {
        // The welcome chooses the mode, and applies it at the end.
        guard !UserDefaults.standard.bool(forKey: Welcome.key) else { return }
        NSApp.setActivationPolicy(mode == .window ? .regular : .accessory)
        if mode == .window { mainWindow?.orderFront(nil) } else { mainWindow?.close() }
        // Changing the policy deactivates the app some time later. The mode is chosen in the settings window, so
        // keep that one active: it would otherwise ignore the next click.
        guard settingsWindow.isVisible else { return }
        for delay in [0, 0.4] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [self] in
                if settingsWindow.isVisible, !NSApp.isActive || !settingsWindow.isKeyWindow {
                    bringForward(settingsWindow)
                }
            }
        }
    }

    /// macOS may refuse to activate the app, mostly without a Dock icon, and would then leave the window behind
    /// others. `orderFrontRegardless` does not depend on that.
    private func bringForward(_ window: NSWindow?) {
        window?.makeKeyAndOrderFront(nil)
        window?.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func showMainWindow(_ sender: Any?) { bringForward(mainWindow) }

    @objc func showSettings(_ sender: Any?) {
        if !settingsWindow.isVisible { settingsWindow.center() }
        bringForward(settingsWindow)
    }

    @objc func showAbout(_ sender: Any?) {
        if !aboutWindow.isVisible { aboutWindow.center() }
        bringForward(aboutWindow)
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        notifier.checkPermission()
        cloud.fetch()
    }

    /// Runs when the app is opened again. In menu bar mode the settings are the only window, and a way back
    /// when the menu bar has no room for the timer.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        settings.mode == .window ? showMainWindow(nil) : showSettings(nil)
        return false
    }
}

extension AppDelegate: NSWindowDelegate {
    func windowDidMove(_ notification: Notification) { mainWindow?.saveFrame() }
    func windowDidResize(_ notification: Notification) { mainWindow?.saveFrame() }

    func windowWillClose(_ notification: Notification) {
        if let window = notification.object as? NSWindow, window === welcomeWindow { finishWelcome() }
    }
}
