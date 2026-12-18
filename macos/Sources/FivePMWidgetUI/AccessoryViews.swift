import FivePMCore
import SwiftUI
import WidgetKit

/// The Lock Screen's own designs, small and in one colour, or the widget's design everywhere else.
struct AccessorySwitch<Content: View>: View {
    let entry: CountdownEntry
    @ViewBuilder let content: Content
    @Environment(\.widgetFamily) private var family

    var body: some View {
        #if os(iOS)
        switch family {
        case .accessoryInline: InlineView(entry: entry)
        case .accessoryRectangular: RectangularView(entry: entry)
        case .accessoryCircular: CircularView(entry: entry)
        default: content
        }
        #else
        content
        #endif
    }
}

#if os(iOS)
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

/// The time left over its caption, under the clock.
private struct RectangularView: View {
    let entry: CountdownEntry

    var body: some View {
        TimeLeft(entry: entry, size: 34, subtitleSize: 13)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The time left as a ring of the 12-hour clock, like the dial, with "7h" or "19m" inside.
private struct CircularView: View {
    let entry: CountdownEntry

    var body: some View {
        let countdown = entry.countdown
        Gauge(value: min(Double(countdown.totalMinutes) / (12 * 60), 1)) {
            Text(countdown.isOvertime ? "Over" : "Left")
        } currentValueLabel: {
            Text(countdown.label(as: .short))
                .font(SpaceGrotesk.font(size: 15, weight: 700, tabularDigits: true))
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .widgetAccentable()
    }
}
#endif
