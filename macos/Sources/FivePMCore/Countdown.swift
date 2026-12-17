import Foundation

/// A time of day to count down to.
public struct TargetTime: Hashable, Sendable {
    public var hour: Int
    public var minute: Int

    public init(hour: Int = 17, minute: Int = 0) {
        self.hour = hour
        self.minute = minute
    }

    /// The next moment this time occurs, strictly after `date`.
    public func next(after date: Date, calendar: Calendar = .current) -> Date {
        calendar.nextDate(
            after: date,
            matching: DateComponents(hour: hour, minute: minute, second: 0),
            matchingPolicy: .nextTime
        ) ?? date
    }

    /// How much of the day from `start` to this target has passed at `date`, from 0 to 1.
    /// Nil before the day has started.
    public func dayProgress(from start: TargetTime, at date: Date, calendar: Calendar = .current) -> Double? {
        let end = next(after: date, calendar: calendar)
        guard let begin = calendar.nextDate(
            after: end,
            matching: DateComponents(hour: start.hour, minute: start.minute, second: 0),
            matchingPolicy: .nextTime,
            direction: .backward
        ), begin <= date else { return nil }
        return date.timeIntervalSince(begin) / end.timeIntervalSince(begin)
    }

    /// "5:00 PM" or "17:00", following the Mac's 24-hour time setting.
    public var label: String { label(in: .current) }

    func label(in locale: Locale) -> String {
        if [.zeroToTwentyThree, .oneToTwentyFour].contains(locale.hourCycle) {
            return String(format: "%02d:%02d", hour, minute)
        }
        let displayHour = hour % 12 == 0 ? 12 : hour % 12
        return String(format: "%d:%02d %@", displayHour, minute, hour >= 12 ? "PM" : "AM")
    }

    /// Every half hour of the day, as offered in Settings.
    public static let choices = (0..<48).map { TargetTime(hour: $0 / 2, minute: $0 % 2 * 30) }
}

/// Time left until a target, rounded down to the minute.
public struct Countdown: Equatable, Sendable {
    public let hours: Int
    public let minutes: Int

    public init(to target: TargetTime, from date: Date, calendar: Calendar = .current) {
        let seconds = Int(target.next(after: date, calendar: calendar).timeIntervalSince(date))
        hours = seconds / 3600
        minutes = seconds % 3600 / 60
    }

    /// "07:19"
    public var label: String { String(format: "%02d:%02d", hours, minutes) }
}
