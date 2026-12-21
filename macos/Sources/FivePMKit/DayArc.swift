import FivePMCore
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
    let colors: SkyColors
    let label: Label
    /// Whether to draw the horizon. Over a sea, its edge is the horizon already.
    let showsHorizon: Bool

    public init(
        progress: Double?, isOvertime: Bool, isDayOff: Bool, start: String, end: String, scale: CGFloat = 1,
        colors: SkyColors = .standard, showsHorizon: Bool = true,
        @ViewBuilder label: () -> Label
    ) {
        self.showsHorizon = showsHorizon
        (self.progress, self.isOvertime, self.isDayOff) = (progress, isOvertime, isDayOff)
        (self.start, self.end, self.scale, self.colors, self.label) = (start, end, scale, colors, label())
    }

    public var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            // The horizon leaves room for the labels under it.
            let center = CGPoint(x: size.width / 2, y: size.height - 16 * scale)
            let radius = CGSize(width: size.width / 2 - 18 * scale, height: size.height - 32 * scale)
            let shown = progress ?? (isOvertime ? 1 : 0)
            let color = isDayOff ? colors.label : colors.sun
            ZStack {
                if showsHorizon {
                    Path {
                        $0.move(to: CGPoint(x: 6 * scale, y: center.y))
                        $0.addLine(to: CGPoint(x: size.width - 6 * scale, y: center.y))
                    }
                    .stroke(colors.line, lineWidth: scale)
                }
                // The arc stops at the horizon: its rounded ends would otherwise poke below it.
                ZStack {
                    // Only the part still ahead: the filled part is see-through, and would show the dashes.
                    Self.arc(center: center, radius: radius, from: shown, to: 1)
                        .stroke(
                            colors.line,
                            style: StrokeStyle(lineWidth: 2 * scale, dash: [3 * scale, 4 * scale]))
                    if shown > 0 {
                        Self.arc(center: center, radius: radius, from: 0, to: shown)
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
                .foregroundStyle(colors.label)
                if let progress {
                    ZStack {
                        Circle().fill(color.opacity(0.25)).frame(width: 22 * scale, height: 22 * scale)
                        Circle().fill(color).frame(width: 14 * scale, height: 14 * scale)
                    }
                    .position(Self.point(center: center, radius: radius, at: progress))
                } else {
                    Image(systemName: "moon.fill")
                        .font(.system(size: 14 * scale))
                        .foregroundStyle(colors.label)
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

    private static func arc(center: CGPoint, radius: CGSize, from start: Double, to end: Double) -> Path {
        Path { path in
            path.move(to: point(center: center, radius: radius, at: start))
            for step in 1...60 {
                path.addLine(to: point(center: center, radius: radius, at: start + (end - start) * Double(step) / 60))
            }
        }
    }
}

/// One letter per day, in the order of the user's region: today in orange, days off dimmed.
public struct WeekStrip: View {
    let workingDays: Set<Int>
    let today: Int
    let colors: SkyColors
    let scale: CGFloat
    private var calendar: Calendar { .forWeek }

    public init(workingDays: Set<Int>, today: Int, scale: CGFloat = 1, colors: SkyColors = .standard) {
        (self.workingDays, self.today, self.scale, self.colors) = (workingDays, today, scale, colors)
    }

    public var body: some View {
        HStack(spacing: 4 * scale) {
            ForEach(calendar.weekdaysInOrder, id: \.self) { weekday in
                let isToday = weekday == today
                let isOn = workingDays.contains(weekday)
                Text(calendar.veryShortStandaloneWeekdaySymbols[weekday - 1])
                    .font(.system(size: 11 * scale, weight: isToday ? .semibold : .regular))
                    .frame(maxWidth: .infinity, minHeight: 18 * scale)
                    .foregroundStyle(isToday ? colors.onSun : isOn ? colors.text : colors.label.opacity(0.6))
                    .background(
                        RoundedRectangle(cornerRadius: 4 * scale)
                            .fill(isToday ? colors.sun : isOn ? colors.dayFill : Color.clear))
            }
        }
    }
}

/// The colours of the day's arc and of the week.
public struct SkyColors: Sendable {
    /// The sun, the part of the arc behind it, and today.
    public var sun: Color
    /// The horizon, and the arc still ahead.
    public var line: Color
    /// The times under the arc, the moon, and days off.
    public var label: Color
    /// The working days' letters, and the fill behind them.
    public var text: Color
    public var dayFill: Color
    /// Today's letter, over the sun's colour.
    public var onSun: Color

    public init(sun: Color, line: Color, label: Color, text: Color, dayFill: Color, onSun: Color) {
        (self.sun, self.line, self.label, self.text, self.dayFill, self.onSun) =
            (sun, line, label, text, dayFill, onSun)
    }

    /// The system's colours, for the Mac's menu.
    public static let standard = SkyColors(
        sun: .orange, line: .secondary.opacity(0.35), label: .secondary, text: .primary,
        dayFill: .secondary.opacity(0.15), onSun: .white)
}
