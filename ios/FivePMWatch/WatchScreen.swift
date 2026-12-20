import FivePMCore
import FivePMKit
import FivePMWidgetUI
import SwiftUI

/// The countdown, in the design and colours chosen on this Watch.
struct WatchScreen: View {
    @ObservedObject var settings: SettingsStore
    let notifier: Notifier
    let cloud: CloudSync
    @AppStorage(ScreenDesign.key) private var design = ScreenDesign.arc
    @AppStorage(SkyTheme.key) private var theme = SkyTheme.forNewUsers
    /// With the wrist down, on a Watch whose screen stays on.
    @Environment(\.isLuminanceReduced) private var isDimmed
    @State private var page = Page.countdown

    private enum Page { case countdown, settings }

    var body: some View {
        // The settings are one swipe, or one turn of the crown, below the countdown.
        TabView(selection: $page) {
            GeometryReader { geometry in
                TimelineView(.justAfterEveryMinute) { context in
                    WatchCountdown(
                        settings: settings, design: design,
                        palette: isDimmed ? .night : theme.palette(at: context.date, settings: settings),
                        date: context.date, size: geometry.size)
                }
            }
            .ignoresSafeArea()
            .tag(Page.countdown)
            // The stack keeps the time of day readable over the scrolled settings.
            NavigationStack { WatchSettingsScreen(settings: settings, notifier: notifier, cloud: cloud) }
                // What is selected, in the app's orange.
                .accentColor(Color(hex: 0xFF8A5B))
                .tag(Page.settings)
        }
        .tabViewStyle(.verticalPage)
        .onChange(of: isDimmed) { if isDimmed { page = .countdown } }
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
    private var horizon: CGFloat { (size.height * 0.83).rounded() }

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
        timeLeft(alignment: .center, scale: 1.13)
            .padding(.horizontal, 8)
            .offset(y: size.height * 0.135)
        DayArc(
            progress: settings.target.dayProgress(from: settings.dayStart, at: date),
            isOvertime: countdown.isOvertime, isDayOff: false, start: settings.dayStart.label,
            end: settings.target.label, colors: palette.arc(isDayOff: isDayOff),
            showsHorizon: false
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

    private func timeLeft(alignment: HorizontalAlignment, scale: CGFloat = 1) -> some View {
        let base = size.width * (countdown.isOvertime ? 0.23 : 0.26)
        let digits = base * scale
        return VStack(alignment: alignment, spacing: 0) {
            Text(countdown.label)
                .font(SpaceGrotesk.font(size: digits, weight: 700, tabularDigits: true))
                .tracking(digits * -0.025)
                .foregroundStyle(palette.ink)
                .frame(height: digits)
            Text(isDayOff ? "Day off" : countdown.caption)
                .font(SpaceGrotesk.font(size: max(13, base * 0.28), weight: 400))
                .foregroundStyle(palette.ink.opacity(0.85))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .accessibilityElement(children: .combine)
    }
}
