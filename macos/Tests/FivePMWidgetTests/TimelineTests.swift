import FivePMCore
import Foundation
import Testing
@testable import FivePMWidget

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
    entries.map { Countdown(to: $0.target, from: $0.date, calendar: calendar("UTC")).label }
}

@Test func changesAfterEachWholeMinuteLeft() {
    let entries = CountdownEntry.timeline(to: TargetTime(), from: at(9, 40, 30), minutes: 2, calendar: calendar("UTC"))
    #expect(entries.map(\.date) == [at(9, 40, 30), at(9, 41, 1), at(9, 42, 1)])
    #expect(labels(entries) == ["07:19", "07:18", "07:17"])
}

@Test func rollsOverAtTheTarget() {
    let entries = CountdownEntry.timeline(to: TargetTime(), from: at(16, 58, 30), minutes: 3, calendar: calendar("UTC"))
    #expect(entries.map(\.date) == [at(16, 58, 30), at(16, 59, 1), at(17, 0), at(17, 0, 1), at(17, 1, 1)])
    #expect(labels(entries) == ["00:01", "00:00", "24:00", "23:59", "23:58"])
}

/// What the widget shows must match the countdown at every whole second, also across daylight saving changes.
@Test(arguments: [
    ("UTC", "2026-12-16T16:00:00Z"), ("UTC", "2026-12-16T17:00:00Z"),
    ("Europe/Paris", "2026-03-29T00:00:10Z"), ("Europe/Paris", "2026-10-25T00:00:10Z"),
])
func matchesTheCountdownEverySecond(timeZone: String, start: String) throws {
    let calendar = calendar(timeZone)
    let start = try Date(start, strategy: .iso8601)
    let entries = CountdownEntry.timeline(to: TargetTime(), from: start, minutes: 180, calendar: calendar)
    #expect(entries.count <= 182)
    let mismatch = (0..<180 * 60).map { start.addingTimeInterval(Double($0)) }.first { now in
        let current = entries.last { $0.date <= now }!
        return Countdown(to: current.target, from: current.date, calendar: calendar)
            != Countdown(to: TargetTime(), from: now, calendar: calendar)
    }
    #expect(mismatch == nil)
}
