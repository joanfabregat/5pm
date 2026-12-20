import FivePMCore
import FivePMKit
import SwiftUI

/// The settings, in a sheet. Changes apply at once.
struct SettingsScreen: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var notifier: Notifier
    @ObservedObject var cloud: CloudSync
    @Environment(\.dismiss) private var dismiss
    @AppStorage(ScreenDesign.key) private var design = ScreenDesign.arc
    @AppStorage(SkyTheme.key) private var theme = SkyTheme.ember
    @AppStorage(LiveActivities.key) private var showsLiveActivity = false

    var body: some View {
        NavigationStack {
            Form {
                screen
                colors
                day
                notifications
                liveActivity
                if CloudSync.isAvailable { sync }
                about
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }

    private var screen: some View {
        Section {
            DesignPicker(settings: settings, theme: theme, selection: $design)
                .padding(.vertical, 8)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
        } header: {
            Text("Screen")
        }
    }

    private var colors: some View {
        Section {
            ThemePicker(selection: $theme).padding(.vertical, 4)
        } footer: {
            Text("The sky is always dark blue before and after your day.")
        }
    }

    private var liveActivity: some View {
        Section {
            Toggle(isOn: $showsLiveActivity) {
                Text("Live Activity")
                Text("The time left on the Lock Screen and in the Dynamic Island")
            }
        } footer: {
            Text("It starts when you open 5pm on a working day. iOS ends Live Activities after 8 hours.")
        }
    }

    private var day: some View {
        Section {
            TimePicker(title: "Target time", time: $settings.target)
            TimePicker(title: "Day starts at", subtitle: "For the sun", time: $settings.dayStart)
            Toggle(isOn: $settings.countsOvertime) {
                Text("Count overtime")
                Text("Goes negative after the target, until midnight")
            }
            VStack(alignment: .leading, spacing: 10) {
                Text("Working days")
                WorkingDaysPicker(days: $settings.workingDays, size: 36)
                    .frame(maxWidth: .infinity)
                Text("Days off: no notifications")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
    }

    private var notifications: some View {
        Section {
            Toggle("Notify at \(settings.target.label)", isOn: $settings.notifiesAtTarget)
            Picker("Warn before", selection: $settings.warningMinutes) {
                Text("Never").tag(0)
                ForEach([5, 10, 15, 30, 60], id: \.self) { Text("\($0) minutes") }
            }
            if notifier.permission != .allowed, !settings.reminders.isEmpty {
                if notifier.permission == .denied {
                    Button {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Text("Not allowed")
                        Text("Turn on notifications for 5pm in Settings")
                    }
                } else {
                    LabeledContent("Waiting for your permission") { ProgressView() }
                }
            }
        } header: {
            Text("Notifications")
        } footer: {
            Text("Notifications arrive even when 5pm is closed.")
        }
    }

    private var sync: some View {
        Section {
            Toggle(isOn: $settings.syncsWithICloud) {
                Text("Sync with iCloud")
                Text(cloud.problem ?? "Times, working days and notifications, with your Mac and other devices.")
            }
            if settings.syncsWithICloud { SyncStatus(cloud: cloud) }
        }
    }

    private var about: some View {
        Section {
            LabeledContent("Version", value: Bundle.main.shortVersion)
            Link("5pm.joanfabregat.com", destination: URL(string: "https://5pm.joanfabregat.com")!)
            Link(
                "Privacy policy",
                destination: URL(string: "https://5pm.joanfabregat.com/privacy")!)
            NavigationLink("Acknowledgements") { Acknowledgements() }
        } header: {
            Text("About")
        } footer: {
            Text("A minimalist countdown to the end of your workday, made by Joan Fabrégat.")
        }
    }
}

/// A quarter hour of the day, from a menu.
private struct TimePicker: View {
    let title: LocalizedStringKey
    var subtitle: LocalizedStringKey?
    @Binding var time: TargetTime

    var body: some View {
        Picker(selection: $time) {
            ForEach(TargetTime.choices, id: \.self) { Text($0.label) }
        } label: {
            Text(title)
            if let subtitle { Text(subtitle) }
        }
    }
}

/// The licences of the open-source software in the app.
private struct Acknowledgements: View {
    private let text: String = {
        let url = Bundle.main.url(forResource: "SpaceGrotesk-OFL", withExtension: "txt")
        let licence = url.flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? "The licence is missing."
        return "5pm uses this open-source software. Thank you to its authors.\n\n"
            + "Space Grotesk, https://github.com/floriankarsten/space-grotesk\n\n" + licence
    }()

    var body: some View {
        ScrollView {
            Text(text)
                .font(.system(.footnote, design: .monospaced))
                .textSelection(.enabled)
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Acknowledgements")
        .navigationBarTitleDisplayMode(.inline)
    }
}

extension Bundle {
    var shortVersion: String { object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0" }
}
