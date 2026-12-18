import FivePMCore
import SwiftUI

/// The look of the app on this Watch. The hours and the working days come from the iPhone.
struct WatchSettingsScreen: View {
    @ObservedObject var settings: SettingsStore
    @AppStorage(ScreenDesign.key) private var design = ScreenDesign.arc
    @AppStorage(SkyTheme.key) private var theme = SkyTheme.forNewUsers

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                TimelineView(.justAfterEveryMinute) { context in
                    HStack(spacing: 12) {
                        ForEach(ScreenDesign.allCases, id: \.self) {
                            thumbnail($0, date: settings.daytime(near: context.date))
                        }
                    }
                }
                ThemePicker(selection: $theme, size: 26)
                Text("Set your hours and working days in 5pm on your iPhone.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 4)
        }
        .navigationTitle("Settings")
        // What is selected, in the app's orange.
        .accentColor(Color(hex: 0xFF8A5B))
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
