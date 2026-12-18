import FivePMCore
import SwiftUI

/// How the countdown screen looks. Each device keeps its own choice.
enum ScreenDesign: String, CaseIterable {
    /// The time over the day's arc, with the sea under its horizon.
    case arc
    /// The Sunset widget's scene: the sun goes down into the sea as the day ends.
    case sunset

    static let key = "screenDesign"

    var name: LocalizedStringKey {
        switch self {
        case .arc: "Arc"
        case .sunset: "Sunset"
        }
    }
}

extension SettingsStore {
    /// `date`, or a moment in the afternoon when the night would hide the theme, for previews of the screen.
    func daytime(near date: Date) -> Date {
        guard target.dayProgress(from: dayStart, at: date) == nil,
            let start = Calendar.current.date(
                bySettingHour: dayStart.hour, minute: dayStart.minute, second: 0, of: date),
            let end = Calendar.current.date(bySettingHour: target.hour, minute: target.minute, second: 0, of: date),
            start < end
        else { return date }
        return start.addingTimeInterval(end.timeIntervalSince(start) * 0.7)
    }
}

extension TimelineSchedule where Self == PeriodicTimelineSchedule {
    /// At the exact start of a minute, the countdown would still show the minute before.
    /// The reference date is on a minute boundary.
    static var justAfterEveryMinute: Self { .init(from: Date(timeIntervalSinceReferenceDate: 0.1), by: 60) }
}
