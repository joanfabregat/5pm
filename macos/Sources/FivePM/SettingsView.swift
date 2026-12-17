import AppKit
import FivePMCore
import SwiftUI

/// A standard settings window: it fits its content, and changes apply at once.
final class SettingsWindow: NSWindow {
    init(settings: SettingsStore, updater: Updater) {
        super.init(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        title = "5pm Settings"
        isReleasedWhenClosed = false
        isRestorable = false
        contentViewController = NSHostingController(rootView: SettingsView(settings: settings, updater: updater))
    }

    /// Escape closes the window.
    override func cancelOperation(_ sender: Any?) { performClose(sender) }
}

struct SettingsView: View {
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
            if settings.showsMenuBarTimer {
                Section("Menu bar timer") {
                    Picker("Icon", selection: $settings.menuBarIcon) {
                        ForEach(MenuBarIcon.allCases, id: \.self) { icon in
                            Label {
                                Text(icon.name)
                            } icon: {
                                if let image = icon.image { Image(nsImage: image) }
                            }
                        }
                    }
                    Toggle(isOn: $settings.menuBarColors) {
                        Text("Change color")
                        Text("Orange in the last hour, red in overtime")
                    }
                }
            }
            Section {
                timePicker(selection: $settings.target) { Text("Target time") }
                timePicker(selection: $settings.dayStart) {
                    Text("Day starts at")
                    Text("For the sun in the widgets")
                }
                Toggle(isOn: $settings.countsOvertime) {
                    Text("Count overtime")
                    Text("Goes negative after the target, until midnight")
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
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 360)
        .fixedSize()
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

extension Bundle {
    var shortVersion: String { object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0" }
}
