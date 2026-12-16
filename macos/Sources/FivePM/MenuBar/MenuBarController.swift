import AppKit
import FivePMCore

/// Shows the countdown in the menu bar while `settings.showInMenuBar` is on.
@MainActor
final class MenuBarController {
    init(settings: SettingsStore, openWindow: @escaping () -> Void) {}
}
