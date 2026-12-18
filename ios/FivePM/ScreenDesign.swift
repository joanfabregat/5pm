import FivePMCore
import FivePMWidgetUI
import SwiftUI

/// How the countdown screen looks. Each device keeps its own choice.
enum ScreenDesign: String, CaseIterable {
    /// The time over the day's arc, with the sea under its horizon.
    case arc
    /// The Sunset widget's scene: the sun goes down into the sea as the day ends.
    case sunset

    var name: LocalizedStringKey {
        switch self {
        case .arc: "Arc"
        case .sunset: "Sunset"
        }
    }

    static let key = "screenDesign"

    /// The screen in this design and theme, at `date`.
    @MainActor @ViewBuilder
    func screen(settings: SettingsStore, theme: SkyTheme, date: Date) -> some View {
        switch self {
        case .arc: ArcLayout(settings: settings, theme: theme, date: date)
        case .sunset: SunsetLayout(settings: settings, theme: theme, date: date)
        }
    }
}

/// The designs side by side, each a small copy of the screen as it is now, or by day when it is night.
/// Tapping one chooses it.
struct DesignPicker: View {
    @ObservedObject var settings: SettingsStore
    let theme: SkyTheme
    @Binding var selection: ScreenDesign
    var width: CGFloat = 120

    /// The screen is drawn at an iPhone's size, then scaled down, so it looks as it will.
    private static let screen = CGSize(width: 393, height: 852)

    var body: some View {
        TimelineView(.everyMinute) { context in
            HStack(spacing: 24) {
                ForEach(ScreenDesign.allCases, id: \.self) { design in
                    thumbnail(design, date: daytime(context.date))
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    /// `date`, or a moment in the afternoon when the night would hide the theme.
    private func daytime(_ date: Date) -> Date {
        guard settings.target.dayProgress(from: settings.dayStart, at: date) == nil,
            let start = Calendar.current.date(
                bySettingHour: settings.dayStart.hour, minute: settings.dayStart.minute, second: 0, of: date),
            let end = Calendar.current.date(
                bySettingHour: settings.target.hour, minute: settings.target.minute, second: 0, of: date),
            start < end
        else { return date }
        return start.addingTimeInterval(end.timeIntervalSince(start) * 0.7)
    }

    private func thumbnail(_ design: ScreenDesign, date: Date) -> some View {
        let scale = width / Self.screen.width
        let isSelected = design == selection
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return Button {
            selection = design
        } label: {
            VStack(spacing: 10) {
                design.screen(settings: settings, theme: theme, date: date)
                    .frame(width: Self.screen.width, height: Self.screen.height)
                    .scaleEffect(scale, anchor: .topLeading)
                    .frame(width: width, height: Self.screen.height * scale, alignment: .topLeading)
                    .clipShape(shape)
                    .overlay {
                        shape.strokeBorder(isSelected ? Color.accentColor : Color.secondary.opacity(0.3),
                                           lineWidth: isSelected ? 3 : 1)
                    }
                    .allowsHitTesting(false)
                HStack(spacing: 6) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                    Text(design.name)
                }
                .font(.subheadline)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(design.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// The time left in the sky of the Sunset widget's scene.
struct SunsetLayout: View {
    @ObservedObject var settings: SettingsStore
    let theme: SkyTheme
    let date: Date

    var body: some View {
        let countdown = Countdown(to: settings.target, from: date, overtime: settings.countsOvertime)
        let palette = theme.palette(at: date, settings: settings)
        GeometryReader { geometry in
            let size = geometry.size
            let digits = min(max(64, size.width * (countdown.isOvertime ? 0.25 : 0.29)), size.height * 0.2, 200)
            VStack(alignment: .leading, spacing: 8) {
                Text(countdown.label)
                    .font(SpaceGrotesk.font(size: digits, weight: 700, tabularDigits: true))
                    .tracking(digits * -0.025)
                    .foregroundStyle(palette.ink)
                Text(settings.workingDays.contains(Calendar.current.component(.weekday, from: date)) ? countdown.caption : "Day off")
                    .font(SpaceGrotesk.font(size: digits * 0.19, weight: 400))
                    .foregroundStyle(palette.ink.opacity(0.85))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .accessibilityElement(children: .combine)
            .padding(.horizontal, 28)
            .padding(.top, size.height * 0.1)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background {
                SunsetScene(
                    date: date, target: settings.target, dayStart: settings.dayStart, colors: palette.scene)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
            }
        }
    }
}
