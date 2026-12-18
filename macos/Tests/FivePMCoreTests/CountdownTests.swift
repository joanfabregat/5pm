import Foundation
import Testing
@testable import FivePMCore

private var utc: Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}
private func at(_ hour: Int, _ minute: Int, _ second: Int = 0) -> Date {
    utc.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: hour, minute: minute, second: second))!
}

private func label(_ date: Date, _ target: TargetTime = TargetTime(), overtime: Bool) -> String {
    Countdown(to: target, from: date, overtime: overtime, calendar: utc).label
}

@Test func roundsDownToTheMinute() {
    for overtime in [true, false] {
        #expect(label(at(9, 40, 30), overtime: overtime) == "07:19")
    }
}
@Test func rollsOverAtTheTarget() {
    #expect(label(at(17, 0), overtime: false) == "24:00")
    #expect(label(at(17, 0, 1), overtime: false) == "23:59")
}
@Test func countsOvertimeUntilMidnight() {
    #expect(label(at(17, 0), overtime: true) == "00:00")
    #expect(label(at(17, 0, 59), overtime: true) == "00:00")
    #expect(label(at(17, 12), overtime: true) == "\u{2212}00:12")
    #expect(label(at(23, 59, 59), overtime: true) == "\u{2212}06:59")
    #expect(label(at(0, 0), overtime: true) == "17:00")
    #expect(label(at(12, 0), TargetTime(hour: 0), overtime: true) == "12:00")
}
@Test func formatsTargets() {
    let us = Locale(identifier: "en_US"), us24 = Locale(identifier: "en_US@hours=h23")
    #expect(TargetTime(hour: 0, minute: 30).label(in: us) == "12:30 AM")
    #expect(TargetTime(hour: 12).label(in: us) == "12:00 PM")
    #expect(TargetTime().label(in: us) == "5:00 PM")
    #expect(TargetTime().label(in: us24) == "17:00")
    #expect(TargetTime(hour: 9, minute: 30).label(in: Locale(identifier: "fr_FR")) == "09:30")
    #expect(TargetTime.choices.count == 96)
    #expect(TargetTime.choices[69] == TargetTime(hour: 17, minute: 15))
}
@Test func tracksTheDay() {
    let start = TargetTime(hour: 9)
    func progress(_ date: Date, _ target: TargetTime = TargetTime()) -> Double? {
        target.dayProgress(from: start, at: date, calendar: utc)
    }
    #expect(progress(at(8, 59)) == nil)
    #expect(progress(at(9, 0)) == 0)
    #expect(progress(at(13, 0)) == 0.5)
    #expect(progress(at(17, 0)) == nil)
    // A night shift ends on the next day.
    #expect(progress(at(21, 0), TargetTime(hour: 9)) == 0.5)
}

@Test func writesTheTimeInEachFormat() {
    func labels(_ date: Date) -> [String] {
        let countdown = Countdown(to: TargetTime(), from: date, overtime: true, calendar: utc)
        return MenuBarTime.allCases.map(countdown.label(as:))
    }
    #expect(labels(at(9, 41)) == ["07:19", "7h 19m", "7h", ""])
    #expect(labels(at(16, 18)) == ["00:42", "42m", "42m", ""])
    #expect(labels(at(17, 0)) == ["00:00", "0m", "0m", ""])
    #expect(labels(at(18, 5)) == ["\u{2212}01:05", "\u{2212}1h 5m", "\u{2212}1h", ""])
}

@Test func snapsToQuarterHours() {
    #expect(TargetTime(hour: 17, minute: 7).snapped() == TargetTime(hour: 17))
    #expect(TargetTime(hour: 17, minute: 8).snapped() == TargetTime(hour: 17, minute: 15))
    #expect(TargetTime(hour: 23, minute: 55).snapped() == TargetTime(hour: 0))
    #expect(TargetTime(hour: 17).snapped(1) == TargetTime(hour: 17, minute: 15))
    #expect(TargetTime(hour: 17, minute: 7).snapped(1) == TargetTime(hour: 17, minute: 15))
    #expect(TargetTime(hour: 17).snapped(-1) == TargetTime(hour: 16, minute: 45))
    #expect(TargetTime(hour: 17, minute: 7).snapped(-1) == TargetTime(hour: 17))
    #expect(TargetTime(hour: 0).snapped(-1) == TargetTime(hour: 23, minute: 45))
}

@Test func remindsOnWorkingDays() {
    func times(_ target: TargetTime, before: Int, days: Set<Int>) -> [DateComponents] {
        Reminder.all(for: target, minutesBefore: before, workingDays: days).map(\.time)
    }
    #expect(times(TargetTime(), before: 0, days: Set(1...7)) == [DateComponents(hour: 17, minute: 0)])
    #expect(times(TargetTime(), before: 15, days: Set(2...6))
        == (2...6).map { DateComponents(hour: 16, minute: 45, weekday: $0) })
    // The warning for Monday at midnight comes on Sunday, and Sunday's on Saturday.
    #expect(times(TargetTime(hour: 0), before: 15, days: [1, 2, 4])
        == [1, 3, 7].map { DateComponents(hour: 23, minute: 45, weekday: $0) })
    #expect(times(TargetTime(), before: 0, days: []).isEmpty)
}

@Test func readsWorkingDays() {
    var calendar = utc
    calendar.locale = Locale(identifier: "en_US")  // Weekends are Saturday (7) and Sunday (1).
    let defaults = UserDefaults(suiteName: "days-\(UUID())")!
    #expect(SettingsStore.workingDays(in: defaults, calendar: calendar) == Set(1...7))
    defaults.set(true, forKey: "workingDaysOnly")
    #expect(SettingsStore.workingDays(in: defaults, calendar: calendar) == Set(2...6))
    defaults.set([1, 4, 9], forKey: "workingDays")
    #expect(SettingsStore.workingDays(in: defaults, calendar: calendar) == [1, 4])
}
