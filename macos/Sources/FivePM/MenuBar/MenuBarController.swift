import AppKit
import Combine
import FivePMCore
import SwiftUI

/// Shows the countdown in the menu bar: always in menu bar mode, and as an option in window mode.
@MainActor
final class MenuBarController: NSObject {
    private let settings: SettingsStore
    private let updater: Updater
    private let openWindow: () -> Void
    private let openSettings: () -> Void
    private let openAbout: () -> Void
    private lazy var updateItem = item("", #selector(installUpdate))
    private let updateSeparator = NSMenuItem.separator()
    private let header = MenuHeaderModel()
    private lazy var headerItem: NSMenuItem = {
        let item = NSMenuItem()
        let view = NSHostingView(rootView: MenuHeader(model: header))
        view.frame.size = view.fittingSize
        item.view = view
        return item
    }()
    private lazy var openItem = item("Open 5pm", #selector(open))
    private lazy var menu = makeMenu()
    private var settingsChanges: AnyCancellable?

    // These only exist while the item is shown.
    private var statusItem: NSStatusItem?
    private var timer: DispatchSourceTimer?
    private var clockChanges: AnyCancellable?

    init(
        settings: SettingsStore, updater: Updater, openWindow: @escaping () -> Void,
        openSettings: @escaping () -> Void, openAbout: @escaping () -> Void
    ) {
        self.settings = settings
        self.updater = updater
        self.openWindow = openWindow
        self.openSettings = openSettings
        self.openAbout = openAbout
        super.init()
        update()
        // This fires before the values change, so wait until they have.
        settingsChanges = settings.objectWillChange
            .merge(with: updater.$availableVersion.removeDuplicates().map { _ in })
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.update() }
    }

    private func update() { settings.showsMenuBarTimer ? show() : hide() }

    private func show() {
        if statusItem == nil {
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
            item.button?.font = .monospacedDigitSystemFont(
                ofSize: NSFont.menuBarFont(ofSize: 0).pointSize, weight: .regular)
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
        openItem.isHidden = settings.mode == .menuBar
        updateItem.title = "Update to 5pm \(updater.availableVersion ?? "")…"
        updateItem.isHidden = updater.availableVersion == nil
        updateSeparator.isHidden = updateItem.isHidden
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
        let countdown = Countdown(to: settings.target, from: now, overtime: settings.countsOvertime)
        let progress = settings.target.dayProgress(from: settings.dayStart, at: now)
        header.countdown = countdown
        header.dayStart = settings.dayStart
        header.progress = progress
        header.workingDays = settings.workingDays
        header.today = Calendar.current.component(.weekday, from: now)
        if let button = statusItem?.button {
            let isDayOff = !settings.isWorkingDay(now)
            button.show(
                countdown, dayProgress: progress,
                icon: settings.menuBarIcon, time: settings.menuBarTime,
                colored: settings.menuBarColors && !isDayOff, hasUpdate: updater.availableVersion != nil)
            button.appearsDisabled = isDayOff
        }
        let hours = countdown.hours == 0 ? "" : "\(count(countdown.hours, "hour")) "
        statusItem?.button?.setAccessibilityLabel(
            "\(hours)\(count(countdown.minutes, "minute")) \(countdown.caption)\(updater.availableVersion == nil ? "" : ", update available")")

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
        menu.addItem(updateItem)
        menu.addItem(updateSeparator)
        menu.addItem(headerItem)
        menu.addItem(.separator())
        menu.addItem(openItem)
        menu.addItem(item("Settings…", #selector(showSettings), key: ","))
        menu.addItem(.separator())
        menu.addItem(item("About 5pm", #selector(showAbout)))
        menu.addItem(withTitle: "Quit 5pm", action: #selector(NSApplication.terminate), keyEquivalent: "q").target = NSApp
        return menu
    }

    private func item(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func installUpdate() { updater.installUpdate() }
    @objc private func open() { openWindow() }
    @objc private func showSettings() { openSettings() }
    @objc private func showAbout() { openAbout() }
}
