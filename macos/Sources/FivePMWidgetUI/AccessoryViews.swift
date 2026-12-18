import FivePMCore
import SwiftUI
import WidgetKit

/// The designs of the Lock Screen and the watch face, small and often in one colour, or the widget's design
/// everywhere else.
struct AccessorySwitch<Content: View>: View {
    let entry: CountdownEntry
    @ViewBuilder let content: Content
    @Environment(\.widgetFamily) private var family

    var body: some View {
        #if os(macOS)
        content
        #else
        switch family {
        case .accessoryInline: InlineView(entry: entry)
        case .accessoryRectangular: RectangularView(entry: entry)
        case .accessoryCircular: CircularView(entry: entry)
        #if os(watchOS)
        case .accessoryCorner: CornerView(entry: entry)
        #endif
        default: content
        }
        #endif
    }
}

#if !os(macOS)
/// "07:19 until 5:00 PM", next to the date.
private struct InlineView: View {
    let entry: CountdownEntry

    var body: some View {
        let countdown = entry.countdown
        ViewThatFits {
            Text("\(countdown.label) \(countdown.caption)")
            Text(countdown.label)
        }
    }
}

/// The time left over its caption, under the clock. On a Watch, a bar shows how much of the day has passed.
private struct RectangularView: View {
    let entry: CountdownEntry
    private let theme = Theme()

    var body: some View {
        #if os(watchOS)
        VStack(alignment: .leading, spacing: 5) {
            TimeLeft(entry: entry, size: 32, subtitleSize: 13)
            Gauge(value: entry.dayProgress ?? (entry.countdown.isOvertime ? 1 : 0)) { EmptyView() }
                .gaugeStyle(.accessoryLinearCapacity)
                .tint(theme.accent(entry.countdown))
                .widgetAccentable()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        #else
        TimeLeft(entry: entry, size: 34, subtitleSize: 13)
            .frame(maxWidth: .infinity, alignment: .leading)
        #endif
    }
}

private extension CountdownEntry {
    /// The time left as a part of the 12-hour clock, like the dial.
    var dialShare: Double { min(Double(countdown.totalMinutes) / (12 * 60), 1) }
}

/// The time left as a ring of the 12-hour clock, like the dial, with "7h" or "19m" inside.
private struct CircularView: View {
    let entry: CountdownEntry
    private let theme = Theme()

    var body: some View {
        let countdown = entry.countdown
        Gauge(value: entry.dialShare) {
            Text(countdown.isOvertime ? "Over" : "Left")
        } currentValueLabel: {
            Text(countdown.label(as: .short))
                .font(SpaceGrotesk.font(size: 15, weight: 700, tabularDigits: true))
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .tint(theme.accent(countdown))
        .widgetAccentable()
    }
}

#if os(watchOS)
/// "7h" or "19m" in a corner of the watch face, with the dial as a bar that follows the edge.
private struct CornerView: View {
    let entry: CountdownEntry
    private let theme = Theme()

    var body: some View {
        let countdown = entry.countdown
        Text(countdown.label(as: .short))
            .font(SpaceGrotesk.font(size: 20, weight: 700, tabularDigits: true))
            .foregroundStyle(theme.accent(countdown))
            .widgetCurvesContent()
            .widgetLabel {
                Gauge(value: entry.dialShare) { EmptyView() }
                    .gaugeStyle(.accessoryLinearCapacity)
                    .tint(theme.accent(countdown))
            }
            .widgetAccentable()
    }
}
#endif
#endif
