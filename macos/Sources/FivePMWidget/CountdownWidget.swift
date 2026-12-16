import FivePMCore
import SwiftUI
import WidgetKit

struct CountdownEntry: TimelineEntry { let date: Date }

struct CountdownProvider: TimelineProvider {
    func placeholder(in context: Context) -> CountdownEntry { CountdownEntry(date: .now) }
    func getSnapshot(in context: Context, completion: @escaping (CountdownEntry) -> Void) {
        completion(CountdownEntry(date: .now))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<CountdownEntry>) -> Void) {
        completion(Timeline(entries: [CountdownEntry(date: .now)], policy: .atEnd))
    }
}

struct CountdownWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "CountdownWidget", provider: CountdownProvider()) { entry in
            Text(Countdown(to: SettingsStore.target(), from: entry.date).label)
                .containerBackground(.fill.tertiary, for: .widget)
        }
    }
}

@main
struct FivePMWidgets: WidgetBundle {
    var body: some Widget { CountdownWidget() }
}
