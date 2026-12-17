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
    let us = Locale(identifier: "en_US"), us24 = Locale(identifier: "en_US@hours=h23")
    #expect(TargetTime(hour: 0, minute: 30).label(in: us) == "12:30 AM")
    #expect(TargetTime(hour: 12).label(in: us) == "12:00 PM")
    #expect(TargetTime().label(in: us) == "5:00 PM")
    #expect(TargetTime().label(in: us24) == "17:00")
    #expect(TargetTime(hour: 9, minute: 30).label(in: Locale(identifier: "fr_FR")) == "09:30")
    #expect(TargetTime.choices.count == 48)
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
