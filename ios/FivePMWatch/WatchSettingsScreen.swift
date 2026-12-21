import FivePMCore
import FivePMKit
import SwiftUI

/// The settings on the Watch. The look is this Watch's own, and the rest follows the iPhone and iCloud.
struct WatchSettingsScreen: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var notifier: Notifier
    @ObservedObject var cloud: CloudSync

    var body: some View {
        List {
            Section {
                WatchDesignPicker(settings: settings)
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
            }
            WatchDaySection(settings: settings)
            notifications
            if CloudSync.isAvailable {
                Toggle(isOn: $settings.syncsWithICloud) {
                    Text("Sync with iCloud")
                    Text(cloud.problem ?? "Your day, with your Mac and other devices. 5pm on your iPhone syncs by itself.")
                }
                .tint(.accentColor)
                if settings.syncsWithICloud { SyncStatus(cloud: cloud) }
            }
            // At the very end, out of the way.
            Text("5pm \(Bundle.main.versionAndBuild)")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
        }
        .navigationTitle("Settings")
    }

    private var notifications: some View {
        Section {
            Toggle("Notify at \(settings.target.label)", isOn: $settings.notifiesAtTarget)
                .tint(.accentColor)
            Picker("Warn before", selection: $settings.warningMinutes) {
                Text("Never").tag(0)
                ForEach([5, 10, 15, 30, 60], id: \.self) { Text("\($0) minutes") }
            }
        } footer: {
            if notifier.isHandledElsewhere {
                Text("Your iPhone sends them.")
            } else if notifier.permission == .denied, !settings.reminders.isEmpty {
                Text("Not allowed. Turn on notifications for 5pm in Settings.")
            } else {
                Text("Only on this Apple Watch.")
            }
        }
    }
}
