import SwiftUI

/// Half an ellipse over a horizon. During the day the sun climbs from the left end and sets at the right one,
/// filling the arc behind it. Before the day starts and in overtime, a moon hangs over the matching end.
/// The day's start and target sit under the ends. `scale` grows everything but the arc's own size, which follows
/// the view's.
public struct DayArc<Label: View>: View {
    let progress: Double?
    let isOvertime: Bool
    let isDayOff: Bool
    let start: String
    let end: String
    let scale: CGFloat
    let label: Label

    public init(
        progress: Double?, isOvertime: Bool, isDayOff: Bool, start: String, end: String, scale: CGFloat = 1,
        @ViewBuilder label: () -> Label
    ) {
        (self.progress, self.isOvertime, self.isDayOff) = (progress, isOvertime, isDayOff)
        (self.start, self.end, self.scale, self.label) = (start, end, scale, label())
    }

    public var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            // The horizon leaves room for the labels under it.
            let center = CGPoint(x: size.width / 2, y: size.height - 16 * scale)
            let radius = CGSize(width: size.width / 2 - 18 * scale, height: size.height - 32 * scale)
            let shown = progress ?? (isOvertime ? 1 : 0)
            let color = isDayOff ? Color.secondary : Color.orange
            ZStack {
                Path {
                    $0.move(to: CGPoint(x: 6 * scale, y: center.y))
                    $0.addLine(to: CGPoint(x: size.width - 6 * scale, y: center.y))
                }
                    .stroke(Color.secondary.opacity(0.35), lineWidth: scale)
                // The arc stops at the horizon: its rounded ends would otherwise poke below it.
                ZStack {
                    Self.arc(center: center, radius: radius, to: 1)
                        .stroke(
                            Color.secondary.opacity(0.35),
                            style: StrokeStyle(lineWidth: 2 * scale, dash: [3 * scale, 4 * scale]))
                    if shown > 0 {
                        Self.arc(center: center, radius: radius, to: shown)
                            .stroke(color, style: StrokeStyle(lineWidth: 3 * scale, lineCap: .round))
                    }
                }
                .mask(alignment: .top) { Rectangle().frame(height: center.y) }
                label.position(x: center.x, y: center.y - 22 * scale)
                Group {
                    Text(start).position(x: center.x - radius.width, y: center.y + 9 * scale)
                    Text(end).position(x: center.x + radius.width, y: center.y + 9 * scale)
                }
                .font(.system(size: 10 * scale).monospacedDigit())
                .foregroundStyle(.secondary)
                if let progress {
                    ZStack {
                        Circle().fill(color.opacity(0.25)).frame(width: 22 * scale, height: 22 * scale)
                        Circle().fill(color).frame(width: 14 * scale, height: 14 * scale)
                    }
                    .position(Self.point(center: center, radius: radius, at: progress))
                } else {
                    Image(systemName: "moon.fill")
                        .font(.system(size: 14 * scale))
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

/// One letter per day, in the order of the user's region: today in orange, days off dimmed.
public struct WeekStrip: View {
    let workingDays: Set<Int>
    let today: Int
    let scale: CGFloat
    private let calendar = Calendar.current

    public init(workingDays: Set<Int>, today: Int, scale: CGFloat = 1) {
        (self.workingDays, self.today, self.scale) = (workingDays, today, scale)
    }

    public var body: some View {
        HStack(spacing: 4 * scale) {
            ForEach((0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }, id: \.self) { weekday in
                let isToday = weekday == today
                let isOn = workingDays.contains(weekday)
                Text(calendar.veryShortStandaloneWeekdaySymbols[weekday - 1])
                    .font(.system(size: 11 * scale, weight: isToday ? .semibold : .regular))
                    .frame(maxWidth: .infinity, minHeight: 18 * scale)
                    .foregroundStyle(isToday ? Color.white : isOn ? Color.primary : Color.secondary.opacity(0.6))
                    .background(
                        RoundedRectangle(cornerRadius: 4 * scale)
                            .fill(isToday ? Color.orange : isOn ? Color.secondary.opacity(0.15) : Color.clear))
            }
        }
    }
}
