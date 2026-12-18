import FivePMCore
import FivePMKit
import SwiftUI

/// The settings on the Watch. The look is this Watch's own, and the rest follows the iPhone and iCloud.
struct WatchSettingsScreen: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var notifier: Notifier
    @ObservedObject var cloud: CloudSync
    @AppStorage(ScreenDesign.key) private var design = ScreenDesign.arc
    @AppStorage(SkyTheme.key) private var theme = SkyTheme.forNewUsers

    var body: some View {
        List {
            Section {
                VStack(spacing: 16) {
                    TimelineView(.justAfterEveryMinute) { context in
                        HStack(spacing: 12) {
                            ForEach(ScreenDesign.allCases, id: \.self) {
                                thumbnail($0, date: settings.daytime(near: context.date))
                            }
                        }
                    }
                    ThemePicker(selection: $theme, size: 26)
                }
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
            }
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
            }
        }
    }

    /// A small copy of the screen, drawn at a Watch's size, then scaled down.
    private func thumbnail(_ design: ScreenDesign, date: Date) -> some View {
        let screen = CGSize(width: 208, height: 248)
        let scale = 76 / screen.width
        let isSelected = design == self.design
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return Button { self.design = design } label: {
            VStack(spacing: 4) {
                WatchCountdown(
                    settings: settings, design: design, palette: theme.palette(at: date, settings: settings),
                    date: date, size: screen)
                    .scaleEffect(scale, anchor: .topLeading)
                    .frame(width: screen.width * scale, height: screen.height * scale, alignment: .topLeading)
                    .clipShape(shape)
                    .padding(4)
                    .overlay {
                        if isSelected {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(Color.accentColor, lineWidth: 2.5)
                        }
                    }
                Text(design.name).font(.footnote)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(design.name)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }
}
