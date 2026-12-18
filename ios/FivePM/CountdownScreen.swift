import FivePMCore
import FivePMKit
import SwiftUI

/// The app's one screen: the time left, and under it the day's arc and the week.
struct CountdownScreen: View {
    @ObservedObject var settings: SettingsStore
    let notifier: Notifier
    let cloud: CloudSync
    @State private var showsSettings = false

    /// Just after the start of every minute. The reference date is on a minute boundary.
    private let everyMinute = PeriodicTimelineSchedule(from: Date(timeIntervalSinceReferenceDate: 0.1), by: 60)

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            TimelineView(everyMinute) { context in
                let day = Day(settings: settings, date: context.date)
                if size.width > size.height * 1.2 {
                    HStack(spacing: 40) {
                        timeLeft(day, width: size.width / 2)
                        sky(day).frame(maxWidth: 520)
                    }
                    .padding(.horizontal, 40)
                } else {
                    VStack(spacing: 0) {
                        Spacer()
                        timeLeft(day, width: size.width)
                        Spacer()
                        sky(day).frame(maxWidth: 520)
                        Spacer().frame(height: size.height * 0.08)
                    }
                    .padding(.horizontal, 24)
                }
            }
            .frame(width: size.width, height: size.height)
        }
        .overlay(alignment: .topTrailing) {
            Button { showsSettings = true } label: {
                Image(systemName: "gearshape")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                    .padding(16)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Settings")
        }
        .sheet(isPresented: $showsSettings) {
            SettingsScreen(settings: settings, notifier: notifier, cloud: cloud)
        }
    }

    /// "07:19" over "until 5:00 PM", as large as the width allows. Overtime is narrower, to leave room for the
    /// minus sign.
    private func timeLeft(_ day: Day, width: CGFloat) -> some View {
        let digits = min(max(64, width * (day.countdown.isOvertime ? 0.27 : 0.32)), 224)
        let caption = min(max(17, digits * 0.17), 32)
        return VStack(spacing: 6) {
            Text(day.countdown.label)
                .font(SpaceGrotesk.font(size: digits, weight: 700, tabularDigits: true))
                .tracking(digits * -0.025)
                .frame(height: digits)
            Text(day.isDayOff ? "Day off" : day.countdown.caption)
                .font(SpaceGrotesk.font(size: caption, weight: 400))
                .foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .accessibilityElement(children: .combine)
    }

    /// The sun on its way from the start of the day to the target, and the working days.
    private func sky(_ day: Day) -> some View {
        VStack(spacing: 20) {
            DayArc(
                progress: day.progress, isOvertime: day.countdown.isOvertime, isDayOff: day.isDayOff,
                start: settings.dayStart.label, end: settings.target.label, scale: 1.5
            ) { EmptyView() }
            .aspectRatio(2.2, contentMode: .fit)
            .accessibilityHidden(true)
            WeekStrip(workingDays: settings.workingDays, today: day.weekday, scale: 1.5)
                .accessibilityHidden(true)
        }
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
