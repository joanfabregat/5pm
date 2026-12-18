import Foundation

/// A notification that repeats every day, or every week when it has a weekday.
public struct Reminder: Equatable, Sendable {
    public let title: String
    public let body: String
    public let time: DateComponents

    public static func all(
        for target: TargetTime, minutesBefore: Int, workingDays: Set<Int>
    ) -> [Reminder] {
        let minute = target.hour * 60 + target.minute - minutesBefore
        let startsTheDayBefore = minute < 0
        let time = (minute + 24 * 60) % (24 * 60)
        func reminder(weekday: Int?) -> Reminder {
            Reminder(
                title: minutesBefore == 0 ? "It’s \(target.label)" : "\(minutesBefore) minutes left",
                body: minutesBefore == 0 ? "Time to go." : "Until \(target.label).",
                time: DateComponents(hour: time / 60, minute: time % 60, weekday: weekday))
        }
        guard workingDays.count < 7 else { return [reminder(weekday: nil)] }
        // Weekdays run from 1, Sunday, to 7, Saturday. A warning before midnight comes the day before.
        return workingDays.map { startsTheDayBefore ? ($0 + 5) % 7 + 1 : $0 }
        .sorted()
        .map { reminder(weekday: $0) }
    }
}
