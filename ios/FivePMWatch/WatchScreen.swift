import FivePMCore
import FivePMKit
import FivePMWidgetUI
import SwiftUI

/// The countdown, in the design and colours chosen on this Watch.
struct WatchScreen: View {
    @ObservedObject var settings: SettingsStore
    @AppStorage(ScreenDesign.key) private var design = ScreenDesign.arc
    @AppStorage(SkyTheme.key) private var theme = SkyTheme.forNewUsers
    /// With the wrist down, on a Watch whose screen stays on.
    @Environment(\.isLuminanceReduced) private var isDimmed
    @State private var showsSettings = false

    /// Just after the start of every minute. The reference date is on a minute boundary.
    private let everyMinute = PeriodicTimelineSchedule(from: Date(timeIntervalSinceReferenceDate: 0.1), by: 60)

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                TimelineView(everyMinute) { context in
                    WatchCountdown(
                        settings: settings, design: design,
                        palette: isDimmed ? .night : theme.palette(at: context.date, settings: settings),
                        date: context.date, size: geometry.size)
                }
            }
            .ignoresSafeArea()
            .toolbar {
                if !isDimmed {
                    // In the sea, where it covers nothing.
                    ToolbarItemGroup(placement: .bottomBar) {
                        Spacer()
                        Button("Settings", systemImage: "gearshape") { showsSettings = true }
                        Spacer()
                    }
                }
            }
        }
        .sheet(isPresented: $showsSettings) { WatchSettingsScreen(settings: settings) }
    }
}

struct WatchCountdown: View {
    @ObservedObject var settings: SettingsStore
    let design: ScreenDesign
    let palette: SkyPalette
    let date: Date
    /// The whole screen, under the time of day too.
    let size: CGSize

    private var countdown: Countdown {
        Countdown(to: settings.target, from: date, overtime: settings.countsOvertime)
    }
    private var isDayOff: Bool { !settings.isWorkingDay(date) }
    private var horizon: CGFloat { (size.height * 0.79).rounded() }

    var body: some View {
        ZStack(alignment: .top) {
            switch design {
            case .arc: arc
            case .sunset: sunset
            }
        }
        .frame(width: size.width, height: size.height, alignment: .top)
        // The system writes the time of day in white at the top, which a light sky would hide.
        .background(alignment: .top) {
            if !palette.isDark {
                LinearGradient(colors: [palette.sea.opacity(0.75), .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: size.height * 0.24)
            }
        }
        .background { background }
    }

    @ViewBuilder private var background: some View {
        switch design {
        case .arc:
            VStack(spacing: 0) {
                palette.sky.frame(height: horizon)
                palette.sea
            }
        case .sunset:
            SunsetScene(date: date, target: settings.target, dayStart: settings.dayStart, colors: palette.scene)
                .accessibilityHidden(true)
        }
    }

    /// The time over the day's arc, with the start and the target in the sea.
    @ViewBuilder private var arc: some View {
        let arcHeight = size.height * 0.43
        timeLeft(alignment: .center)
            .padding(.horizontal, 8)
            .offset(y: size.height * 0.15)
        DayArc(
            progress: settings.target.dayProgress(from: settings.dayStart, at: date),
            isOvertime: countdown.isOvertime, isDayOff: false, start: settings.dayStart.label,
            end: settings.target.label, colors: palette.arc(isDayOff: isDayOff)
        ) { EmptyView() }
            .frame(width: size.width - 20, height: arcHeight)
            // DayArc draws its horizon 16 points above its bottom.
            .offset(y: horizon + 16 - arcHeight)
            .accessibilityHidden(true)
    }

    /// The time in the sky, over the sun that goes down into the sea.
    private var sunset: some View {
        timeLeft(alignment: .leading)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .offset(y: size.height * 0.16)
    }

    private func timeLeft(alignment: HorizontalAlignment) -> some View {
        let digits = size.width * (countdown.isOvertime ? 0.23 : 0.26)
        return VStack(alignment: alignment, spacing: 0) {
            Text(countdown.label)
                .font(SpaceGrotesk.font(size: digits, weight: 700, tabularDigits: true))
                .tracking(digits * -0.025)
                .foregroundStyle(palette.ink)
                .frame(height: digits)
            Text(isDayOff ? "Day off" : countdown.caption)
                .font(SpaceGrotesk.font(size: max(13, digits * 0.28), weight: 400))
                .foregroundStyle(palette.ink.opacity(0.85))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .accessibilityElement(children: .combine)
    }
}
