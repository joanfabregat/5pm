import FivePMCore
import SwiftUI
import WidgetKit

/// Colours for the current mode. The accented and vibrant modes ignore hues, so they get the system's levels.
struct Theme: DynamicProperty {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.widgetRenderingMode) private var renderingMode

    var isFullColor: Bool { renderingMode == .fullColor }
    var background: Color { pick(0xFFFFFF, 0x171717, .clear) }
    var primary: Color { pick(0x18181B, 0xF4F4F5, .primary) }
    var secondary: Color { pick(0x71717B, 0x9F9FA9, .secondary) }
    var faint: Color { pick(0xE4E4E7, 0x3F3F46, .primary.opacity(0.2)) }
    var orange: Color { pick(0xFF8A5B, 0xFF8A5B, .primary) }
    private var red: Color { pick(0xE5484D, 0xE5484D, .primary) }

    func accent(_ countdown: Countdown) -> Color { countdown.isOvertime ? red : orange }

    private func pick(_ light: Int, _ dark: Int, _ system: Color) -> Color {
        isFullColor ? Color(hex: colorScheme == .dark ? dark : light) : system
    }
}

extension Color {
    init(hex: Int) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

struct PlainBackground: View {
    private let theme = Theme()
    var body: some View { theme.background }
}

/// "07:19" over "until 17:00", or "-00:12" over "since 17:00" in overtime.
struct TimeLeft: View {
    let entry: CountdownEntry
    let size: CGFloat
    let subtitleSize: CGFloat
    var alignment = HorizontalAlignment.leading
    var onScene = false
    private let theme = Theme()

    var body: some View {
        VStack(alignment: alignment, spacing: size * 0.08) {
            Text(entry.countdown.label)
                .font(SpaceGrotesk.font(size: size, weight: 700, tabularDigits: true))
                .tracking(-0.025 * size)
                .padding(.vertical, -0.138 * size)  // Trims the font's line height to the text size.
                .foregroundStyle(onScene && theme.isFullColor ? .white : theme.primary)
                .widgetAccentable()
            Text(entry.countdown.caption)
                .font(SpaceGrotesk.font(size: subtitleSize, weight: 400))
                .foregroundStyle(onScene && theme.isFullColor ? Color(hex: 0xFFF1E3) : theme.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
    }
}

/// A slice of a circle, clockwise from `start`, with 0 degrees at the top.
struct Slice: Shape {
    var start = 0.0
    let degrees: Double

    func path(in rect: CGRect) -> Path {
        guard degrees < 360 else { return Path(ellipseIn: rect) }
        let center = CGPoint(x: rect.midX, y: rect.midY)
        return Path { path in
            path.move(to: center)
            path.addArc(
                center: center, radius: rect.width / 2,
                startAngle: .degrees(start - 90), endAngle: .degrees(start + degrees - 90), clockwise: false)
            path.closeSubpath()
        }
    }
}
