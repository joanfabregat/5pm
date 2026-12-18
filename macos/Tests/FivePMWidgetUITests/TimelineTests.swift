import FivePMCore
import Foundation
import Testing
@testable import FivePMWidgetUI

private func calendar(_ timeZone: String) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: timeZone)!
    return calendar
}
private func at(_ hour: Int, _ minute: Int, _ second: Double = 0, day: Int = 16) -> Date {
    calendar("UTC").date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
        .addingTimeInterval(second)
}
private func labels(_ entries: [CountdownEntry]) -> [String] {
    entries.map {
        Countdown(to: $0.target, from: $0.date, overtime: $0.countsOvertime, calendar: calendar("UTC")).label
    }
}
private func timeline(from start: Date, minutes: Int, overtime: Bool) -> [CountdownEntry] {
    CountdownEntry(date: start, target: TargetTime(), countsOvertime: overtime)
        .timeline(minutes: minutes, calendar: calendar("UTC"))
}

@Test func changesAfterEachWholeMinuteLeft() {
    let entries = timeline(from: at(9, 40, 30), minutes: 2, overtime: true)
    #expect(entries.map(\.date) == [at(9, 40, 30), at(9, 41, 1), at(9, 42, 1)])
    #expect(labels(entries) == ["07:19", "07:18", "07:17"])
}

@Test func rollsOverAtTheTarget() {
    let entries = timeline(from: at(16, 58, 30), minutes: 3, overtime: false)
    #expect(entries.map(\.date) == [at(16, 58, 30), at(16, 59, 1), at(17, 0), at(17, 0, 1), at(17, 1, 1)])
    #expect(labels(entries) == ["00:01", "00:00", "24:00", "23:59", "23:58"])
}

@Test func countsOvertimeAfterTheTarget() {
    let entries = timeline(from: at(16, 58, 30), minutes: 4, overtime: true)
    #expect(entries.map(\.date) == [at(16, 58, 30), at(16, 59, 1), at(17, 0), at(17, 1), at(17, 2)])
    #expect(labels(entries) == ["00:01", "00:00", "00:00", "\u{2212}00:01", "\u{2212}00:02"])
}

/// What the widget shows must match the countdown at every whole second, also across midnight and
/// daylight saving changes.
@Test(arguments: [
    ("UTC", "2026-12-16T16:00:00Z"), ("UTC", "2026-12-16T17:00:00Z"), ("UTC", "2026-12-16T22:30:15Z"),
    ("Europe/Paris", "2026-03-29T00:00:10Z"), ("Europe/Paris", "2026-10-25T00:00:10Z"),
], [true, false])
func matchesTheCountdownEverySecond(place: (timeZone: String, start: String), overtime: Bool) throws {
    let calendar = calendar(place.timeZone)
    let start = try Date(place.start, strategy: .iso8601)
    let entries = CountdownEntry(date: start, target: TargetTime(), countsOvertime: overtime)
        .timeline(minutes: 180, calendar: calendar)
    #expect(entries.count <= 183)
    func countdown(_ date: Date) -> Countdown {
        Countdown(to: TargetTime(), from: date, overtime: overtime, calendar: calendar)
    }
    var index = 0
    let mismatch = (0..<180 * 60).map { start.addingTimeInterval(Double($0)) }.first { now in
        while index + 1 < entries.count, entries[index + 1].date <= now { index += 1 }
        return countdown(entries[index].date) != countdown(now)
    }
    #expect(mismatch == nil)
}
