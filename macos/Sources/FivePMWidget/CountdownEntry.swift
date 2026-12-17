import FivePMCore
import Foundation
import WidgetKit

struct CountdownEntry: TimelineEntry {
    let date: Date
    let target: TargetTime
    var dayStart = TargetTime(hour: 9)
    var countsOvertime = true

    var countdown: Countdown { countdown(in: .current) }

    private func countdown(in calendar: Calendar) -> Countdown {
        Countdown(to: target, from: date, overtime: countsOvertime, calendar: calendar)
    }

    /// This entry, then one each time the displayed value changes during the next `minutes`.
    ///
    /// Targets are on whole minutes and both directions round down, so the value can only change on a whole
    /// minute (overtime, the target, midnight) or just after it (the countdown), here one second after.
    func timeline(minutes: Int, calendar: Calendar = .current) -> [CountdownEntry] {
        let minute = (date.timeIntervalSinceReferenceDate / 60).rounded(.down) * 60
        var entries = [self]
        for offset in 0...minutes {
            for second in [0, 1] {
                let date = Date(timeIntervalSinceReferenceDate: minute + Double(offset * 60 + second))
                guard date > self.date else { continue }
                let entry = CountdownEntry(
                    date: date, target: target, dayStart: dayStart, countsOvertime: countsOvertime)
                if entry.countdown(in: calendar) != entries.last?.countdown(in: calendar) { entries.append(entry) }
            }
        }
        return entries
    }
}
