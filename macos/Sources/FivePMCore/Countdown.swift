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

    /// The step between the times offered in Settings, in minutes.
    public static let step = 15

    /// Every quarter hour of the day, as offered in Settings.
    public static let choices = stride(from: 0, to: 24 * 60, by: step).map { TargetTime(minuteOfDay: $0) }

    /// Minutes since midnight.
    public var minuteOfDay: Int { hour * 60 + minute }

    /// A time from minutes since midnight, wrapping around the day.
    public init(minuteOfDay: Int) {
        let minutes = (minuteOfDay % (24 * 60) + 24 * 60) % (24 * 60)
        self.init(hour: minutes / 60, minute: minutes % 60)
    }

    /// This time moved to the nearest quarter hour, or to the next or previous one with `direction`.
    public func snapped(_ direction: Int = 0) -> TargetTime {
        let step = Self.step
        let base = direction == 0
            ? (minuteOfDay + step / 2) / step * step
            : direction > 0 ? (minuteOfDay / step + 1) * step : (minuteOfDay + step - 1) / step * step - step
        return TargetTime(minuteOfDay: base)
    }
}

/// Time left until a target or, as overtime, passed since it. Rounded down to the minute.
public struct Countdown: Equatable, Sendable {
    public let target: TargetTime
    public let hours: Int
    public let minutes: Int
    public let isOvertime: Bool

    /// With `overtime`, time past the target counts up until midnight, instead of down to tomorrow's target.
    public init(to target: TargetTime, from date: Date, overtime: Bool, calendar: Calendar = .current) {
        self.target = target
        let next = target.next(after: date, calendar: calendar)
        // A target at midnight has no time left in its day to go over.
        isOvertime = overtime && target != TargetTime(hour: 0) && !calendar.isDate(next, inSameDayAs: date)
        let passed = calendar.date(bySettingHour: target.hour, minute: target.minute, second: 0, of: date) ?? date
        let seconds = Int(isOvertime ? date.timeIntervalSince(passed) : next.timeIntervalSince(date))
        hours = seconds / 3600
        minutes = seconds % 3600 / 60
    }

    public var totalMinutes: Int { hours * 60 + minutes }

    /// "07:19", or "-00:12" in overtime.
    public var label: String {
        String(format: "%@%02d:%02d", isOvertime && totalMinutes > 0 ? "\u{2212}" : "", hours, minutes)
    }

    public func label(as format: MenuBarTime) -> String {
        let sign = isOvertime && totalMinutes > 0 ? "\u{2212}" : ""
        return switch format {
        case .digits: label
        case .units: hours == 0 ? "\(sign)\(minutes)m" : "\(sign)\(hours)h \(minutes)m"
        case .short: hours == 0 ? "\(sign)\(minutes)m" : "\(sign)\(hours)h"
        case .hidden: ""
        }
    }

    /// "until 5:00 PM", or "since 5:00 PM" in overtime.
    public var caption: String { "\(isOvertime ? "since" : "until") \(target.label)" }
}
