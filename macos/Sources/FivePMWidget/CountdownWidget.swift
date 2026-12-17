import FivePMCore
import SwiftUI
import WidgetKit

struct CountdownProvider: TimelineProvider {
    /// Always "07:19 until 5:00 PM", whatever the time and the settings.
    func placeholder(in context: Context) -> CountdownEntry {
        let target = TargetTime()
        return CountdownEntry(date: target.next(after: .now).addingTimeInterval(-(7 * 60 + 19) * 60), target: target)
    }

    func getSnapshot(in context: Context, completion: @escaping (CountdownEntry) -> Void) {
        completion(CountdownEntry(date: .now, target: SettingsStore.target()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CountdownEntry>) -> Void) {
        // Three hours of entries, reloaded after two: a late reload then never shows a stale value.
        let entries = CountdownEntry.timeline(to: SettingsStore.target(), from: .now, minutes: 180)
        completion(Timeline(entries: entries, policy: .after(entries[120].date)))
    }
}

struct CountdownWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "CountdownWidget", provider: CountdownProvider()) { entry in
            CountdownView(entry: entry)
        }
        .configurationDisplayName("Countdown")
        .description("The time left until your target time.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct FivePMWidgets: WidgetBundle {
    init() { SpaceGrotesk.register() }

    var body: some Widget { CountdownWidget() }
}
