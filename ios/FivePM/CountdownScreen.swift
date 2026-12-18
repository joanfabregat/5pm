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

    /// Just after the start of every minute. The reference date is on a minute boundary.
    private let everyMinute = PeriodicTimelineSchedule(from: Date(timeIntervalSinceReferenceDate: 0.1), by: 60)

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            TimelineView(everyMinute) { context in
                design.screen(settings: settings, date: context.date)
                    .frame(width: size.width, height: size.height)
            }
        }
        .overlay(alignment: .topTrailing) {
            Button { showsSettings = true } label: {
                Image(systemName: "gearshape")
                    .font(.title2)
                    .foregroundStyle(.white.opacity(0.8))
                    .padding(16)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Settings")
        }
        .preferredColorScheme(.dark)  // Light status bar over the sky.
        .sheet(isPresented: $showsSettings) {
            SettingsScreen(settings: settings, notifier: notifier, cloud: cloud)
                .preferredColorScheme(nil)
        }
    }
}

/// The time over the day's arc, in the sky, with the sea under the arc's horizon.
struct ArcLayout: View {
    @ObservedObject var settings: SettingsStore
    let date: Date

    var body: some View {
        GeometryReader { geometry in
            arcLayout(Day(settings: settings, date: date), size: geometry.size)
        }
    }

    private func arcLayout(_ day: Day, size: CGSize) -> some View {
        let palette = Palette(day)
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
        .animation(.easeInOut(duration: 1), value: palette.isNight)
    }

    /// "07:19" over "until 5:00 PM", as large as the width allows. Overtime is narrower, to leave room for the
    /// minus sign.
    private func timeLeft(_ day: Day, _ palette: Palette, width: CGFloat) -> some View {
        let digits = min(max(64, width * (day.countdown.isOvertime ? 0.27 : 0.32)), 224)
        let caption = min(max(17, digits * 0.17), 32)
        return VStack(spacing: 6) {
            Text(day.countdown.label)
                .font(SpaceGrotesk.font(size: digits, weight: 700, tabularDigits: true))
                .tracking(digits * -0.025)
                .foregroundStyle(.white)
                .frame(height: digits)
            Text(day.isDayOff ? "Day off" : day.countdown.caption)
                .font(SpaceGrotesk.font(size: caption, weight: 400))
                .foregroundStyle(palette.caption)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .accessibilityElement(children: .combine)
    }

    /// The sun on its way from the start of the day to the target, and the working days.
    private func sky(_ day: Day, _ palette: Palette, scale: CGFloat) -> some View {
        VStack(spacing: 14 * scale) {
            DayArc(
                progress: day.progress, isOvertime: day.countdown.isOvertime, isDayOff: day.isDayOff,
                start: settings.dayStart.label, end: settings.target.label, scale: scale, colors: palette.arc
            ) { EmptyView() }
            .aspectRatio(1.85, contentMode: .fit)
            // DayArc draws its horizon 16 points above its bottom, times its scale.
            .alignmentGuide(.horizon) { $0[.bottom] - 16 * scale }
            .anchorPreference(key: HorizonKey.self, value: .bottom) { $0 }
            .accessibilityHidden(true)
            WeekStrip(workingDays: settings.workingDays, today: day.weekday, scale: scale, colors: palette.arc)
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

/// The Sunset widget's colours: the day's sky and sea, or the night's when the day is over or yet to come.
private struct Palette {
    let isNight: Bool
    let sky: LinearGradient
    let sea: Color
    let caption: Color
    let arc: SkyColors

    init(_ day: Day) {
        isNight = day.progress == nil
        let light = isNight ? Color(hex: 0xDCDDF2) : Color(hex: 0xFFE3A3)
        let deep = isNight ? Color(hex: 0x15173A) : Color(hex: 0x4B2545)
        // A little lighter near the horizon, where the sun sets.
        sky = LinearGradient(
            colors: isNight
                ? [Color(hex: 0x1E2148), Color(hex: 0x2E3366)] : [Color(hex: 0xA63E25), Color(hex: 0xC9552F)],
            startPoint: .top, endPoint: .bottom)
        sea = deep
        caption = Color(hex: 0xFFF1E3).opacity(0.85)
        arc = SkyColors(
            sun: light, line: .white.opacity(0.35), label: Color(hex: 0xFFF1E3).opacity(0.75), text: .white,
            dayFill: .white.opacity(0.12), onSun: deep)
    }
}

private extension Color {
    init(hex: Int) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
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
