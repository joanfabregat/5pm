import FivePMCore
import SwiftUI
import WidgetKit

struct CountdownProvider: TimelineProvider {
    /// Always "07:19" left, whatever the time and the settings.
    func placeholder(in context: Context) -> CountdownEntry {
        let target = TargetTime()
        return CountdownEntry(date: target.next(after: .now).addingTimeInterval(-(7 * 60 + 19) * 60), target: target)
    }

    func getSnapshot(in context: Context, completion: @escaping (CountdownEntry) -> Void) {
        completion(current)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CountdownEntry>) -> Void) {
        // Three hours of entries, reloaded after two: a late reload then never shows a stale value.
        completion(Timeline(entries: current.timeline(minutes: 180), policy: .after(.now + 120 * 60)))
    }

    private var current: CountdownEntry {
        CountdownEntry(
            date: .now, target: SettingsStore.target(), dayStart: SettingsStore.dayStart(),
            countsOvertime: SettingsStore.countsOvertime())
    }
}

/// Each design draws its content and the background that the system may remove. Small places, such as the Lock
/// Screen, get their own designs, unless the content `fitsAccessories` itself.
@MainActor
private func configuration(
    kind: String, name: LocalizedStringKey, description: LocalizedStringKey, families: [WidgetFamily],
    fitsAccessories: Bool = false,
    @ViewBuilder content: @escaping (CountdownEntry) -> some View,
    @ViewBuilder background: @escaping (CountdownEntry) -> some View
) -> some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: CountdownProvider()) { entry in
        Group {
            if fitsAccessories { content(entry) } else { AccessorySwitch(entry: entry) { content(entry) } }
        }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(entry.countdown.label) \(entry.countdown.caption)")
            .containerBackground(for: .widget) { background(entry) }
    }
    .configurationDisplayName(name)
    .description(description)
    .supportedFamilies(families)
    // The designs have their own margins, except on a Watch, where the Smart Stack needs the system's.
    #if !os(watchOS)
    .contentMarginsDisabled()
    #endif
}

public struct CountdownWidget: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        configuration(
            kind: "CountdownWidget", name: "Countdown", description: "Just the time left.",
            families: Families.countdown
        ) { CountdownView(entry: $0) } background: { _ in PlainBackground() }
    }
}

#if !os(watchOS)
public struct SunsetWidget: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        configuration(
            kind: "SunsetWidget", name: "Sunset", description: "The sun goes down as your day ends.",
            families: [.systemSmall, .systemMedium]
        ) { SunsetView(entry: $0) } background: { SunsetScene(entry: $0) }
    }
}
#endif

public struct DialWidget: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        configuration(
            kind: "DialWidget", name: "Timer Dial", description: "The time left as a slice of the clock.",
            families: Families.dial
        ) { DialView(entry: $0) } background: { _ in PlainBackground() }
    }
}

#if !os(watchOS)
public struct HourDotsWidget: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        configuration(
            kind: "HourDotsWidget", name: "Hour Dots", description: "One dot for each hour left.",
            families: [.systemSmall, .systemMedium]
        ) { HourDotsView(entry: $0) } background: { _ in PlainBackground() }
    }
}
#endif

public struct SunPathWidget: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        configuration(
            kind: "SunPathWidget", name: "Sun Path", description: "Where you are between start and finish.",
            families: Families.sunPath, fitsAccessories: true
        ) { SunPathView(entry: $0) } background: { _ in PlainBackground() }
    }
}

/// The sizes of the widgets that also go on the Lock Screen, which only iOS has, and on the watch face.
private enum Families {
    #if os(iOS)
    static let countdown: [WidgetFamily] = [.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline]
    static let dial: [WidgetFamily] = [.systemSmall, .accessoryCircular]
    #elseif os(watchOS)
    static let countdown: [WidgetFamily] = [.accessoryRectangular, .accessoryInline]
    static let dial: [WidgetFamily] = [.accessoryCircular, .accessoryCorner]
    static let sunPath: [WidgetFamily] = [.accessoryRectangular]
    #else
    static let countdown: [WidgetFamily] = [.systemSmall, .systemMedium]
    static let dial: [WidgetFamily] = [.systemSmall]
    #endif
    #if !os(watchOS)
    static let sunPath: [WidgetFamily] = [.systemSmall, .systemMedium]
    #endif
}
