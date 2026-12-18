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

/// The time left under the day's arc, where the sun goes from the day's start to the target, and the week.
struct MenuHeader: View {
    @ObservedObject var model: MenuHeaderModel
    private let calendar = Calendar.current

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
            week.padding(.top, 4)
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .frame(width: 260)
        .accessibilityElement(children: .combine)
    }

    private var isDayOff: Bool { !model.workingDays.contains(model.today) }

    /// One letter per day, in the order of the Mac's region: today in orange, days off dimmed.
    private var week: some View {
        HStack(spacing: 4) {
            ForEach((0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }, id: \.self) { weekday in
                let isToday = weekday == model.today
                let isOn = model.workingDays.contains(weekday)
                Text(calendar.veryShortStandaloneWeekdaySymbols[weekday - 1])
                    .font(.system(size: 11, weight: isToday ? .semibold : .regular))
                    .frame(maxWidth: .infinity, minHeight: 18)
                    .foregroundStyle(isToday ? Color.white : isOn ? Color.primary : Color.secondary.opacity(0.6))
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(isToday ? Color.orange : isOn ? Color.secondary.opacity(0.15) : Color.clear))
            }
        }
    }
}

/// Half an ellipse over a horizon. During the day the sun climbs from the left end and sets at the right one,
/// filling the arc behind it. Before the day starts and in overtime, a moon hangs over the matching end.
/// The day's start and target sit under the ends.
private struct DayArc<Label: View>: View {
    let progress: Double?
    let isOvertime: Bool
    let isDayOff: Bool
    let start: String
    let end: String
    @ViewBuilder let label: Label

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            // The horizon leaves room for the labels under it.
            let center = CGPoint(x: size.width / 2, y: size.height - 16)
            let radius = CGSize(width: size.width / 2 - 18, height: size.height - 32)
            let shown = progress ?? (isOvertime ? 1 : 0)
            let color = isDayOff ? Color.secondary : Color.orange
            ZStack {
                Path {
                    $0.move(to: CGPoint(x: 6, y: center.y))
                    $0.addLine(to: CGPoint(x: size.width - 6, y: center.y))
                }
                    .stroke(Color.secondary.opacity(0.35), lineWidth: 1)
                // The arc stops at the horizon: its rounded ends would otherwise poke below it.
                ZStack {
                    Self.arc(center: center, radius: radius, to: 1)
                        .stroke(Color.secondary.opacity(0.35), style: StrokeStyle(lineWidth: 2, dash: [3, 4]))
                    if shown > 0 {
                        Self.arc(center: center, radius: radius, to: shown)
                            .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    }
                }
                .mask(alignment: .top) { Rectangle().frame(height: center.y) }
                label.position(x: center.x, y: center.y - 22)
                Group {
                    Text(start).position(x: center.x - radius.width, y: center.y + 9)
                    Text(end).position(x: center.x + radius.width, y: center.y + 9)
                }
                .font(.system(size: 10).monospacedDigit())
                .foregroundStyle(.secondary)
                if let progress {
                    ZStack {
                        Circle().fill(color.opacity(0.25)).frame(width: 22, height: 22)
                        Circle().fill(color).frame(width: 14, height: 14)
                    }
                    .position(Self.point(center: center, radius: radius, at: progress))
                } else {
                    Image(systemName: "moon.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.secondary)
                        .position(
                            x: center.x + (isOvertime ? radius.width : -radius.width),
                            y: center.y - radius.height * 0.85)
                }
            }
        }
    }

    private static func point(center: CGPoint, radius: CGSize, at progress: Double) -> CGPoint {
        let angle = Double.pi * (1 - progress)
        return CGPoint(x: center.x + radius.width * cos(angle), y: center.y - radius.height * sin(angle))
    }

    private static func arc(center: CGPoint, radius: CGSize, to progress: Double) -> Path {
        Path { path in
            path.move(to: point(center: center, radius: radius, at: 0))
            for step in 1...60 {
                path.addLine(to: point(center: center, radius: radius, at: progress * Double(step) / 60))
            }
        }
    }
}
