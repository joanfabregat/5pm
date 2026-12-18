import AppKit
import FivePMCore
import FivePMKit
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

/// The time left under the day's arc, where the sun goes from the day's start to the target, and the week.
struct MenuHeader: View {
    @ObservedObject var model: MenuHeaderModel

    var body: some View {
        VStack(spacing: 6) {
            DayArc(
                progress: model.progress, isOvertime: model.countdown.isOvertime, isDayOff: isDayOff,
                start: model.dayStart.label, end: model.countdown.target.label
            ) {
                Text(model.countdown.label)
                    .font(.system(size: 32, weight: .medium).monospacedDigit())
            }
            .frame(height: 112)
            Text(isDayOff ? "Day off" : model.countdown.caption)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            WeekStrip(workingDays: model.workingDays, today: model.today).padding(.top, 4)
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .frame(width: 260)
        .accessibilityElement(children: .combine)
    }

    private var isDayOff: Bool { !model.workingDays.contains(model.today) }
}
