import AppKit
import Combine
import FivePMCore

/// Shows the countdown in the menu bar: always in menu bar mode, and as an option in window mode.
@MainActor
final class MenuBarController: NSObject {
    private let settings: SettingsStore
    private let openWindow: () -> Void
    private let openSettings: () -> Void
    private let targetItem = NSMenuItem()
    private lazy var openItem = item("Open 5pm", #selector(open))
    private lazy var hideItem = item("Hide from Menu Bar", #selector(hideFromMenuBar))
    private lazy var menu = makeMenu()
    private var target: TargetTime
    private var countsOvertime: Bool
    private var settingsChanges: AnyCancellable?

    // These only exist while the item is shown.
    private var statusItem: NSStatusItem?
    private var timer: DispatchSourceTimer?
    private var clockChanges: AnyCancellable?

    init(settings: SettingsStore, openWindow: @escaping () -> Void, openSettings: @escaping () -> Void) {
        self.settings = settings
        self.openWindow = openWindow
        self.openSettings = openSettings
        target = settings.target
        countsOvertime = settings.countsOvertime
        super.init()
        // Use the published values: the store's own properties still hold the old ones at this point.
        settingsChanges = settings.$mode
            .combineLatest(settings.$showInMenuBar, settings.$target, settings.$countsOvertime)
            .sink { [weak self] mode, showInMenuBar, target, countsOvertime in
                guard let self else { return }
                self.target = target
                self.countsOvertime = countsOvertime
                openItem.isHidden = mode == .menuBar
                hideItem.isHidden = mode == .menuBar
                mode == .menuBar || showInMenuBar ? show() : hide()
            }
    }

    private func show() {
        if statusItem == nil {
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
            item.button?.font = .monospacedDigitSystemFont(
                ofSize: NSFont.menuBarFont(ofSize: 0).pointSize, weight: .regular)
            item.button?.image = .settingSun
            item.button?.imagePosition = .imageLeading
            item.menu = menu
            statusItem = item

            clockChanges = NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)
                .merge(
                    with: NotificationCenter.default.publisher(for: .NSSystemClockDidChange),
                    NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange),
                    NotificationCenter.default.publisher(for: NSLocale.currentLocaleDidChangeNotification)
                )
                .receive(on: DispatchQueue.main)
                .sink { [weak self] _ in self?.refresh() }
        }
        refresh()
    }

    private func hide() {
        timer?.cancel()
        timer = nil
        clockChanges = nil
        if let statusItem { NSStatusBar.system.removeStatusItem(statusItem) }
        statusItem = nil
    }

    /// Shows the current value and schedules the next refresh for when it changes.
    private func refresh() {
        let now = Date()
        let countdown = Countdown(to: target, from: now, overtime: countsOvertime)
        targetItem.title = countdown.caption
        statusItem?.button?.title = countdown.label
        let hours = countdown.hours == 0 ? "" : "\(count(countdown.hours, "hour")) "
        statusItem?.button?.setAccessibilityLabel(
            "\(hours)\(count(countdown.minutes, "minute")) \(countdown.caption)")

        // Targets are on whole minutes, so the value changes just after each one.
        let delay = 60 - now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 60) + 0.01

        timer?.cancel()
        // A strict timer is not delayed by App Nap.
        let timer = DispatchSource.makeTimerSource(flags: .strict, queue: .main)
        timer.schedule(wallDeadline: .now() + delay, leeway: .milliseconds(50))
        timer.setEventHandler { [weak self] in self?.refresh() }
        timer.resume()
        self.timer = timer
    }

    private func count(_ value: Int, _ unit: String) -> String {
        "\(value) \(unit)\(value == 1 ? "" : "s")"
    }

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(targetItem)  // Disabled, since it has no action.
        menu.addItem(openItem)
        menu.addItem(item("Settings…", #selector(showSettings)))
        menu.addItem(.separator())
        menu.addItem(hideItem)
        menu.addItem(withTitle: "Quit 5pm", action: #selector(NSApplication.terminate), keyEquivalent: "").target = NSApp
        return menu
    }

    private func item(_ title: String, _ action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    @objc private func open() { openWindow() }
    @objc private func showSettings() { openSettings() }

    @objc private func hideFromMenuBar() { settings.showInMenuBar = false }
}

private extension NSImage {
    /// The app icon's sun, reduced to lines. It is drawn above the middle, level with the menu bar's digits.
    static let settingSun: NSImage = {
        let svg = """
            <svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 18 18" fill="none" \
            stroke="#000" stroke-width="1.6" stroke-linecap="round">\
            <path transform="translate(1.08 0.24) scale(0.88)" d="M4.5 12a4.5 4.5 0 0 1 9 0M1.5 12h15M5.5 15h7M9 3.2v1.6M3.4 6.4l1.1 1.1M14.6 6.4l-1.1 1.1"/></svg>
            """
        let image = NSImage(data: Data(svg.utf8))!
        image.isTemplate = true
        return image
    }()
}
