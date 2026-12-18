import AppKit
import FivePMCore
import SwiftUI

/// A standard settings window: it fits its content, and changes apply at once.
final class SettingsWindow: NSWindow {
    init(settings: SettingsStore, updater: Updater, notifier: Notifier, cloud: CloudSync) {
        super.init(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        isRestorable = false
        toolbarStyle = .preference
        let tabs = NSTabViewController()
        tabs.tabStyle = .toolbar
        tabs.tabViewItems = [
            Self.tab("General", "gearshape", GeneralSettings(settings: settings, updater: updater, cloud: cloud)),
            Self.tab("Window", "macwindow", WindowSettings(settings: settings)),
            Self.tab("Menu Bar", "menubar.rectangle", MenuBarSettings(settings: settings)),
            Self.tab("Notifications", "bell", NotificationSettings(settings: settings, notifier: notifier)),
        ]
        tabs.canPropagateSelectedChildViewControllerTitle = false
        contentViewController = tabs
        title = "5pm Settings"
    }

    private static func tab(_ title: String, _ symbol: String, _ content: some View) -> NSTabViewItem {
        let controller = NSHostingController(
            rootView: content.formStyle(.grouped).scrollDisabled(true).frame(width: 420).fixedSize())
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
    @ObservedObject var cloud: CloudSync

    var body: some View {
        VStack(spacing: 0) {
            ModePicker(mode: $settings.mode, target: settings.target)
                .padding([.top, .horizontal], 20)
            form
        }
    }

    /// On when some days are off. Turning it on starts from the days outside the weekend.
    private var workingDaysOnly: Binding<Bool> {
        Binding {
            settings.workingDays.count < 7
        } set: { isOn in
            settings.workingDays = isOn ? SettingsStore.weekdays() : Set(1...7)
        }
    }

    private var form: some View {
        Form {
            Section {
                LabeledContent("Target time") { TimeField(time: $settings.target, name: "Target time") }
                LabeledContent {
                    TimeField(time: $settings.dayStart, name: "Day starts at")
                } label: {
                    Text("Day starts at")
                    Text("For the sun, moon and pie")
                }
                Toggle(isOn: $settings.countsOvertime) {
                    Text("Count overtime")
                    Text("Goes negative after the target, until midnight")
                }
                // One row: the switch, and once it is on, the days right under it.
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Working days only")
                        Spacer()
                        Toggle("Working days only", isOn: workingDaysOnly)
                            .toggleStyle(.switch)
                            .labelsHidden()
                    }
                    if workingDaysOnly.wrappedValue {
                        HStack {
                            Text("Days off: dimmed timer,\nno notifications")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                            Spacer()
                            WorkingDaysPicker(days: $settings.workingDays)
                        }
                    }
                }
            }
            if CloudSync.isAvailable {
                Section {
                    Toggle(isOn: $settings.syncsWithICloud) {
                        Text("Sync with iCloud")
                        Text(cloud.problem ?? "Times, notifications and the menu bar. Each Mac keeps its own window.")
                    }
                }
            }
            if updater.isEnabled {
                Section {
                    LabeledContent {
                        if updater.availableVersion != nil {
                            Button("Update…", action: updater.installUpdate).buttonStyle(.borderedProminent)
                        } else {
                            Button("Check for Updates") { updater.check(showsResult: true) }
                                .disabled(updater.status == .checking)
                        }
                    } label: {
                        Text("Version \(Bundle.main.shortVersion)")
                        if let status = updater.statusText { Text(status) }
                    }
                    Toggle(isOn: $settings.checksForUpdates) {
                        Text("Check for updates automatically")
                        Text("Once a day, in the background")
                    }
                }
            }
        }
    }
}

private struct WindowSettings: View {
    @ObservedObject var settings: SettingsStore

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $settings.alwaysOnTop) {
                    Text("Keep on top")
                    Text("Stays above your other windows")
                }
                if #available(macOS 26, *) {
                    Slider(value: $settings.transparency, in: 0...1) { Text("Transparency") }
                }
            } footer: {
                if settings.mode == .menuBar {
                    Text("There is no window in menu bar only mode. Choose Window in General to use these.")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .disabled(settings.mode == .menuBar)
        }
    }
}

private struct MenuBarSettings: View {
    @ObservedObject var settings: SettingsStore

    var body: some View {
        Form {
            if settings.mode == .window {
                Toggle("Show timer in menu bar", isOn: $settings.showInMenuBar)
            }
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
                if notifier.permission != .allowed, !settings.reminders.isEmpty {
                    LabeledContent {
                        Button("Open System Settings") {
                            NSWorkspace.shared.open(
                                URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension")!)
                        }
                    } label: {
                        if notifier.permission == .denied {
                            Text("Not allowed")
                            Text("Turn on notifications for 5pm")
                        } else {
                            Text("Waiting for your permission")
                            Text("Click Allow when macOS asks")
                        }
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
