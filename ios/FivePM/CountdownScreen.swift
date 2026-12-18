import FivePMCore
import FivePMKit
import SwiftUI

/// The app's one screen, in the design chosen in Settings, with the settings button.
struct CountdownScreen: View {
    @ObservedObject var settings: SettingsStore
    let notifier: Notifier
    let cloud: CloudSync
    @State private var showsSettings = false
    @AppStorage(ScreenDesign.key) private var design = ScreenDesign.arc
    @AppStorage(SkyTheme.key) private var theme = SkyTheme.ember

    /// Just after the start of every minute. The reference date is on a minute boundary.
    private let everyMinute = PeriodicTimelineSchedule(from: Date(timeIntervalSinceReferenceDate: 0.1), by: 60)

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            TimelineView(everyMinute) { context in
                let palette = theme.palette(at: context.date, settings: settings)
                design.screen(settings: settings, theme: theme, date: context.date)
                    .frame(width: size.width, height: size.height)
                    .overlay(alignment: .topTrailing) { settingsButton(palette) }
                    .preferredColorScheme(palette.colorScheme)  // The status bar, over the sky.
            }
        }
        .sheet(isPresented: $showsSettings) {
            SettingsScreen(settings: settings, notifier: notifier, cloud: cloud)
                .preferredColorScheme(nil)
        }
    }

    private func settingsButton(_ palette: SkyPalette) -> some View {
        Button { showsSettings = true } label: {
            Image(systemName: "gearshape")
                .font(.title2)
                .foregroundStyle(palette.ink.opacity(0.8))
                .padding(16)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Settings")
    }
}

/// The time over the day's arc, in the sky, with the sea under the arc's horizon.
struct ArcLayout: View {
    @ObservedObject var settings: SettingsStore
    let theme: SkyTheme
    let date: Date

    var body: some View {
        GeometryReader { geometry in
            arcLayout(Day(settings: settings, date: date), size: geometry.size)
        }
    }

    private func arcLayout(_ day: Day, size: CGSize) -> some View {
        let palette = theme.palette(at: date, settings: settings)
        // Larger on an iPad, whichever way it is held.
        let scale: CGFloat = min(size.width, size.height) >= 700 ? 2.2 : 1.5
        let maxWidth: CGFloat = scale > 2 ? 720 : 520
        return Group {
            if size.width > size.height * 1.2 {
                // Side by side, the time standing on the same horizon as the arc.
                VStack(spacing: 0) {
                    Spacer()
                    HStack(alignment: .horizon, spacing: 48) {
                        timeLeft(day, palette, width: size.width / 2)
                            .alignmentGuide(.horizon) { $0[.bottom] + 16 * scale }
                            .frame(maxWidth: .infinity)
                        sky(day, palette, scale: scale).frame(maxWidth: maxWidth)
                    }
                    Spacer().frame(height: size.height * 0.1)
                }
                .padding(.horizontal, 48)
            } else {
                VStack(spacing: 0) {
                    Spacer()
                    timeLeft(day, palette, width: size.width)
                    Spacer()
                    sky(day, palette, scale: scale).frame(maxWidth: maxWidth)
                    Spacer().frame(height: size.height * 0.08)
                }
                .padding(.horizontal, 24)
            }
        }
        .frame(width: size.width, height: size.height)
        .backgroundPreferenceValue(HorizonKey.self) { horizon in
            GeometryReader { proxy in
                // DayArc draws its horizon 16 points above its bottom, times its scale.
                let y = horizon.map { proxy[$0].y - 16 * scale } ?? proxy.size.height * 0.75
                VStack(spacing: 0) {
                    palette.sky.frame(height: max(0, y))
                    palette.sea
                }
            }
            .ignoresSafeArea()
        }
        .animation(.easeInOut(duration: 1), value: day.progress == nil)
    }

    /// "07:19" over "until 5:00 PM", as large as the width allows. Overtime is narrower, to leave room for the
    /// minus sign.
    private func timeLeft(_ day: Day, _ palette: SkyPalette, width: CGFloat) -> some View {
        let digits = min(max(64, width * (day.countdown.isOvertime ? 0.27 : 0.32)), 224)
        let caption = min(max(17, digits * 0.17), 32)
        return VStack(spacing: 6) {
            Text(day.countdown.label)
                .font(SpaceGrotesk.font(size: digits, weight: 700, tabularDigits: true))
                .tracking(digits * -0.025)
                .foregroundStyle(palette.ink)
                .frame(height: digits)
            Text(day.isDayOff ? "Day off" : day.countdown.caption)
                .font(SpaceGrotesk.font(size: caption, weight: 400))
                .foregroundStyle(palette.ink.opacity(0.85))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .accessibilityElement(children: .combine)
    }

    /// The sun on its way from the start of the day to the target, and the working days.
    private func sky(_ day: Day, _ palette: SkyPalette, scale: CGFloat) -> some View {
        VStack(spacing: 14 * scale) {
            DayArc(
                progress: day.progress, isOvertime: day.countdown.isOvertime, isDayOff: false,
                start: settings.dayStart.label, end: settings.target.label, scale: scale,
                colors: palette.arc(isDayOff: day.isDayOff)
            ) { EmptyView() }
            .aspectRatio(1.85, contentMode: .fit)
            // DayArc draws its horizon 16 points above its bottom, times its scale.
            .alignmentGuide(.horizon) { $0[.bottom] - 16 * scale }
            .anchorPreference(key: HorizonKey.self, value: .bottom) { $0 }
            .accessibilityHidden(true)
            WeekStrip(workingDays: settings.workingDays, today: day.weekday, scale: scale, colors: palette.week)
                .accessibilityHidden(true)
        }
    }
}

private extension VerticalAlignment {
    /// The line between the sky and the sea.
    enum Horizon: AlignmentID {
        static func defaultValue(in context: ViewDimensions) -> CGFloat { context[.bottom] }
    }
    static let horizon = VerticalAlignment(Horizon.self)
}

/// Where the arc's frame ends, to put the sea under its horizon.
private struct HorizonKey: PreferenceKey {
    static let defaultValue: Anchor<CGPoint>? = nil
    static func reduce(value: inout Anchor<CGPoint>?, nextValue: () -> Anchor<CGPoint>?) {
        value = value ?? nextValue()
    }
}

/// Where the day stands at one moment.
private struct Day {
    let countdown: Countdown
    let progress: Double?
    let weekday: Int
    let isDayOff: Bool

    @MainActor
    init(settings: SettingsStore, date: Date) {
        countdown = Countdown(to: settings.target, from: date, overtime: settings.countsOvertime)
        progress = settings.target.dayProgress(from: settings.dayStart, at: date)
        weekday = Calendar.current.component(.weekday, from: date)
        isDayOff = !settings.workingDays.contains(weekday)
    }
}
