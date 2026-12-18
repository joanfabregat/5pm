import AppKit
import FivePMCore
import SwiftUI

/// What the top of the menu bar menu shows. The controller updates it with the timer.
@MainActor
final class MenuHeaderModel: ObservableObject {
    @Published var countdown = Countdown(to: TargetTime(), from: .now, overtime: false)
    @Published var dayStart = TargetTime(hour: 9)
    @Published var progress: Double?
    @Published var workingDays = Set(1...7)
    @Published var today = 1
}

/// The time left, the day from its start to the target, and the week, with today in orange.
struct MenuHeader: View {
    @ObservedObject var model: MenuHeaderModel
    private let calendar = Calendar.current

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(model.countdown.label)
                    .font(.system(size: 22, weight: .medium).monospacedDigit())
                Spacer()
                Text(isDayOff ? "Day off" : model.countdown.caption)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            timeline
            week
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .frame(width: 240)
        .accessibilityElement(children: .combine)
    }

    private var isDayOff: Bool { !model.workingDays.contains(model.today) }

    /// From the day's start to the target, filled up to now.
    private var timeline: some View {
        let filled = model.progress ?? (model.countdown.isOvertime ? 1 : 0)
        return VStack(spacing: 4) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.secondary.opacity(0.2))
                    Capsule().fill(isDayOff ? Color.secondary : Color.orange)
                        .frame(width: max(8, proxy.size.width * filled))
                }
            }
            .frame(height: 6)
            HStack(spacing: 3) {
                Image(systemName: "sun.max")
                Text(model.dayStart.label)
                Spacer()
                Image(systemName: "moon")
                Text(model.countdown.target.label)
            }
            .font(.system(size: 10))
            .foregroundStyle(.secondary)
        }
    }

    /// One letter per day, in the order of the Mac's region: today in orange, days off dimmed.
    private var week: some View {
        HStack(spacing: 4) {
            ForEach((0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }, id: \.self) { weekday in
                let isToday = weekday == model.today
                let isOn = model.workingDays.contains(weekday)
                Text(calendar.veryShortStandaloneWeekdaySymbols[weekday - 1])
                    .font(.system(size: 10, weight: isToday ? .semibold : .regular))
                    .frame(maxWidth: .infinity, minHeight: 16)
                    .foregroundStyle(isToday ? Color.white : isOn ? Color.primary : Color.secondary.opacity(0.6))
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(isToday ? Color.orange : isOn ? Color.secondary.opacity(0.15) : Color.clear))
            }
        }
    }
}
