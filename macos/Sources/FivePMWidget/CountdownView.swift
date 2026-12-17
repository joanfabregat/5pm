import FivePMCore
import SwiftUI
import WidgetKit

struct CountdownView: View {
    let entry: CountdownEntry

    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let size: CGFloat = family == .systemSmall ? 50 : 96
        VStack(spacing: 4) {
            Text(Countdown(to: entry.target, from: entry.date).label)
                .font(SpaceGrotesk.font(size: size, weight: 700, tabularDigits: true))
                .tracking(-0.025 * size)
                .padding(.vertical, -0.138 * size)  // Trims the font's line height to the text size.
                .foregroundStyle(timeColor)
                .widgetAccentable()
            Text("until \(entry.target.label)")
                .font(SpaceGrotesk.font(size: family == .systemSmall ? 13 : 17, weight: 400))
                .foregroundStyle(subtitleColor)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
        .containerBackground(isDark ? Color(hex: 0x171717) : .white, for: .widget)
    }

    private var isDark: Bool { colorScheme == .dark }

    // Zinc 900/100 and 500/400. The accented and vibrant modes ignore hues, so they get the system's levels.
    private var timeColor: Color {
        guard renderingMode == .fullColor else { return .primary }
        return Color(hex: isDark ? 0xF4F4F5 : 0x18181B)
    }
    private var subtitleColor: Color {
        guard renderingMode == .fullColor else { return .secondary }
        return Color(hex: isDark ? 0x9F9FA9 : 0x71717B)
    }
}

private extension Color {
    init(hex: Int) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}
