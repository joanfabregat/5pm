import AppKit
import FivePMCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings = SettingsStore()
    private var menuBar: MenuBarController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        SpaceGrotesk.register()
        menuBar = MenuBarController(settings: settings) { [weak self] in self?.showMainWindow() }
    }

    func showMainWindow() {}
}
