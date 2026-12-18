import FivePMCore
import FivePMKit
import SwiftUI

/// The settings on the Watch. The look is this Watch's own, and the rest follows the iPhone and iCloud.
struct WatchSettingsScreen: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var cloud: CloudSync
    @AppStorage(ScreenDesign.key) private var design = ScreenDesign.arc
    @AppStorage(SkyTheme.key) private var theme = SkyTheme.forNewUsers

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                NavigationLink { WatchDayScreen(settings: settings) } label: {
                    VStack(alignment: .leading) {
                        Text("Your day")
                        Text(verbatim: "\(settings.dayStart.label) – \(settings.target.label)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 8)
                }
                TimelineView(.justAfterEveryMinute) { context in
                    HStack(spacing: 12) {
                        ForEach(ScreenDesign.allCases, id: \.self) {
                            thumbnail($0, date: settings.daytime(near: context.date))
                        }
                    }
                }
                ThemePicker(selection: $theme, size: 26)
                if CloudSync.isAvailable { sync }
            }
            .padding(.horizontal, 10)
        }
        .navigationTitle("Settings")
        // What is selected, in the app's orange.
        .accentColor(Color(hex: 0xFF8A5B))
    }

    private var sync: some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle("Sync with iCloud", isOn: $settings.syncsWithICloud)
            Text(cloud.problem ?? "Your day, with your Mac and other devices. 5pm on your iPhone syncs by itself.")
                .font(.footnote)
                .foregroundStyle(.secondary)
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
