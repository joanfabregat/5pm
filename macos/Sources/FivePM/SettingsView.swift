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
                Picker("Target time", selection: targetIndex) {
                    ForEach(TargetTime.choices.indices, id: \.self) { index in
                        Text(TargetTime.choices[index].label).tag(index)
                    }
                }
            }
            Section {
                if #available(macOS 26, *) {
                    Slider(value: $settings.transparency, in: 0...1) { Text("Transparency") }
                }
                Toggle("Always on top", isOn: $settings.alwaysOnTop)
                Toggle("Show in menu bar", isOn: $settings.showInMenuBar)
                Toggle(isOn: $settings.hideFromDock) {
                    Text("Hide from Dock and ⌘-Tab")
                    Text("Available when shown in the menu bar")
                }
                .disabled(!settings.showInMenuBar)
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

    private var targetIndex: Binding<Int> {
        Binding(
            get: { TargetTime.choices.firstIndex(of: settings.target) ?? -1 },
            set: { settings.target = TargetTime.choices[$0] }
        )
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
