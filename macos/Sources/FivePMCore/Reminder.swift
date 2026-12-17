import Foundation

/// A notification that repeats every day, or every week when it has a weekday.
public struct Reminder: Equatable, Sendable {
    public let title: String
    public let body: String
    public let time: DateComponents

    public static func all(
        for target: TargetTime, minutesBefore: Int, workingDaysOnly: Bool, calendar: Calendar = .current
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
        guard workingDaysOnly else { return [reminder(weekday: nil)] }
        // Which days make the weekend depends on the Mac's region.
        return (0..<7).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: .now),
                !calendar.isDateInWeekend(day) else { return nil }
            let weekday = calendar.component(.weekday, from: day)
            return startsTheDayBefore ? (weekday + 5) % 7 + 1 : weekday
        }
        .sorted()
        .map { reminder(weekday: $0) }
    }
}
