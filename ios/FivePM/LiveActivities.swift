import ActivityKit
import Combine
import FivePMCore
import FivePMWidgetUI
import Foundation

/// Keeps the Live Activity in line with the settings: one per working day, from the moment the app opens until
/// the target, and on into overtime when it counts.
///
/// iOS lets an app start a Live Activity only while it is open, unless a server sends a push, and 5pm has none.
/// So the activity starts the first time the app opens on a working day, and the system ends it after 8 hours.
@MainActor
final class LiveActivities {
    static let key = "showsLiveActivity"

    private let settings: SettingsStore
    private var subscriptions: Set<AnyCancellable> = []

    init(settings: SettingsStore) { self.settings = settings }

    /// On unless the user turned it off.
    static var isOn: Bool { UserDefaults.standard.object(forKey: key) as? Bool ?? true }

    func start() {
        // Wait until the values have changed.
        settings.objectWillChange.receive(on: DispatchQueue.main)
            .merge(with: NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification).map { _ in })
            .debounce(for: .milliseconds(300), scheduler: DispatchQueue.main)
            .sink { [weak self] in self?.refresh() }
            .store(in: &subscriptions)
        refresh()
    }

    /// Starts, updates or ends the activity. Called when the app opens and when a setting changes.
    func refresh(now: Date = .now) {
        let state = Self.isOn && ActivityAuthorizationInfo().areActivitiesEnabled ? today(at: now) : nil
        Task {
            // Read the activities in the task, which keeps them out of the main actor's hands.
            var running = Activity<CountdownAttributes>.activities
            guard let state else {
                for activity in running { await activity.end(nil, dismissalPolicy: .immediate) }
                return
            }
            let content = ActivityContent(state: state, staleDate: state.end)
            if running.isEmpty {
                if now < state.end {
                    _ = try? Activity.request(attributes: CountdownAttributes(), content: content, pushType: nil)
                }
                return
            }
            let activity = running.removeFirst()
            if activity.content.state != state { await activity.update(content) }
            for extra in running { await extra.end(nil, dismissalPolicy: .immediate) }
        }
    }

    /// Today's day, while it shows: from its start, or from now, to the target, and until midnight in overtime.
    private func today(at now: Date) -> CountdownAttributes.ContentState? {
        let calendar = Calendar.current
        guard settings.workingDays.contains(calendar.component(.weekday, from: now)),
            let end = calendar.date(
                bySettingHour: settings.target.hour, minute: settings.target.minute, second: 0, of: now),
            now < end || settings.countsOvertime
        else { return nil }
        let dayStart = calendar.date(
            bySettingHour: settings.dayStart.hour, minute: settings.dayStart.minute, second: 0, of: now)
        // The bar needs a start before the end.
        let start = min(dayStart ?? now, now, end.addingTimeInterval(-60))
        return CountdownAttributes.ContentState(
            start: start, end: end, countsOvertime: settings.countsOvertime, endLabel: settings.target.label)
    }
}
