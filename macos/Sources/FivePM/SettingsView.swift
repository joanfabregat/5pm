import AppKit
import FivePMCore
import SwiftUI

/// A standard settings window: it fits its content, and changes apply at once.
final class SettingsWindow: NSWindow {
    init(settings: SettingsStore, updater: Updater, notifier: Notifier) {
        super.init(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        isRestorable = false
        toolbarStyle = .preference
        let tabs = NSTabViewController()
        tabs.tabStyle = .toolbar
        tabs.tabViewItems = [
            Self.tab("General", "gearshape", GeneralSettings(settings: settings, updater: updater)),
            Self.tab("Menu Bar", "menubar.rectangle", MenuBarSettings(settings: settings)),
            Self.tab("Notifications", "bell", NotificationSettings(settings: settings, notifier: notifier)),
        ]
        tabs.canPropagateSelectedChildViewControllerTitle = false
        contentViewController = tabs
        title = "5pm Settings"
    }

    private static func tab(_ title: String, _ symbol: String, _ content: some View) -> NSTabViewItem {
        let controller = NSHostingController(
            rootView: content.formStyle(.grouped).scrollDisabled(true).frame(width: 360).fixedSize())
        controller.sizingOptions = .preferredContentSize
        controller.title = title
        let item = NSTabViewItem(viewController: controller)
        item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        return item
    }

    /// Escape closes the window.
    override func cancelOperation(_ sender: Any?) { performClose(sender) }
}

private struct GeneralSettings: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var updater: Updater

    var body: some View {
        Form {
            Section {
                Picker("Show 5pm in", selection: $settings.mode) {
                    Text("Window").tag(AppMode.window)
                    Text("Menu bar only").tag(AppMode.menuBar)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: .infinity)
                if settings.mode == .window {
                    Toggle("Also show in menu bar", isOn: $settings.showInMenuBar)
                    Toggle("Keep window on top", isOn: $settings.alwaysOnTop)
                    if #available(macOS 26, *) {
                        Slider(value: $settings.transparency, in: 0...1) { Text("Window transparency") }
                    }
                }
            } footer: {
                Text(settings.mode == .window
                    ? "Close the window at any time, and click the Dock icon to bring it back."
                    : "No window and no Dock icon. Click the timer in the menu bar for settings.")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Section {
                timePicker(selection: $settings.target) { Text("Target time") }
                timePicker(selection: $settings.dayStart) {
                    Text("Day starts at")
                    Text("For the sun, moon and pie")
                }
                Toggle(isOn: $settings.countsOvertime) {
                    Text("Count overtime")
                    Text("Goes negative after the target, until midnight")
                }
                Toggle(isOn: $settings.workingDaysOnly) {
                    Text("Working days only")
                    Text("Dimmed menu bar, no notifications at weekends")
                }
            }
            if updater.isEnabled {
                Section {
                    LabeledContent {
                        Button("Check for Updates") { updater.check(showsResult: true) }
                            .disabled(updater.status == .checking)
                    } label: {
                        Text("Version \(Bundle.main.shortVersion)")
                        if let updateStatus { Text(updateStatus) }
                    }
                }
            }
        }
    }

    private func timePicker(
        selection: Binding<TargetTime>, @ViewBuilder label: () -> some View
    ) -> some View {
        Picker(selection: selection) {
            ForEach(TargetTime.choices, id: \.self) { Text($0.label) }
        } label: {
            label()
        }
    }

    private var updateStatus: String? {
        switch updater.status {
        case .idle: updater.availableVersion.map { "Version \($0) is available" }
        case .checking: "Checking…"
        case .upToDate: "You’re up to date"
        case .failed: "Could not check for updates"
        }
    }
}

private struct MenuBarSettings: View {
    @ObservedObject var settings: SettingsStore

    var body: some View {
        Form {
            Section {
                // The icon and the time can't both be hidden.
                Picker("Icon", selection: $settings.menuBarIcon) {
                    ForEach(MenuBarIcon.allCases.filter { $0 != .none || settings.menuBarTime != .hidden }, id: \.self) {
                        icon in
                        Label {
                            Text(icon.name)
                        } icon: {
                            if let image = icon.image() { Image(nsImage: image) }
                        }
                    }
                }
                Picker("Time", selection: $settings.menuBarTime) {
                    ForEach(MenuBarTime.allCases.filter { $0 != .hidden || settings.menuBarIcon != .none }, id: \.self) {
                        Text($0.name)
                    }
                }
                Toggle(isOn: $settings.menuBarColors) {
                    Text("Change color")
                    Text("Orange in the last hour, red in overtime")
                }
            } footer: {
                if !settings.showsMenuBarTimer {
                    Text("Turn on “Also show in menu bar” in General to use these.")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .disabled(!settings.showsMenuBarTimer)
        }
    }
}

private struct NotificationSettings: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var notifier: Notifier

    var body: some View {
        Form {
            Section {
                Toggle("Notify at \(settings.target.label)", isOn: $settings.notifiesAtTarget)
                Picker("Warn before", selection: $settings.warningMinutes) {
                    Text("Never").tag(0)
                    ForEach([5, 10, 15, 30, 60], id: \.self) { Text("\($0) minutes") }
                }
                if notifier.isBlocked {
                    LabeledContent {
                        Button("Open System Settings") {
                            NSWorkspace.shared.open(
                                URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension")!)
                        }
                    } label: {
                        Text("Not allowed")
                        Text("Turn on notifications for 5pm")
                    }
                }
            } footer: {
                Text("Notifications arrive even when 5pm is closed.")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

extension Bundle {
    var shortVersion: String { object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0" }
}
