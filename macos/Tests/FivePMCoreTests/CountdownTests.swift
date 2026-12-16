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

@Test func roundsDownToTheMinute() {
    #expect(Countdown(to: TargetTime(), from: at(9, 40, 30), calendar: utc).label == "07:19")
}
@Test func rollsOverAtTheTarget() {
    #expect(Countdown(to: TargetTime(), from: at(17, 0), calendar: utc).label == "24:00")
    #expect(Countdown(to: TargetTime(), from: at(17, 0, 1), calendar: utc).label == "23:59")
}
@Test func formatsTargets() {
    #expect(TargetTime(hour: 0, minute: 30).label == "12:30 AM")
    #expect(TargetTime(hour: 12).label == "12:00 PM")
    #expect(TargetTime().label == "5:00 PM")
    #expect(TargetTime.choices.count == 48)
}
