import FivePMCore
import Foundation
import WidgetKit

struct CountdownEntry: TimelineEntry {
    let date: Date
    let target: TargetTime
    var dayStart = TargetTime(hour: 9)

    var countdown: Countdown { Countdown(to: target, from: date) }

    /// One entry for `start`, then one each time the displayed value changes during the next `minutes`.
    ///
    /// The countdown rounds down, so a new value starts just after each whole minute left, here one second
    /// after. The target itself is the exception: it reads 24:00 at once, then 23:59 a second later.
    static func timeline(
        to target: TargetTime, dayStart: TargetTime = TargetTime(hour: 9), from start: Date, minutes: Int,
        calendar: Calendar = .current
    ) -> [CountdownEntry] {
        let end = target.next(after: start, calendar: calendar)
        let minutesLeft = Int(end.timeIntervalSince(start)) / 60
        var dates = [start]
        for minute in (minutesLeft - minutes + 1...minutesLeft).reversed() {
            let boundary = end.addingTimeInterval(TimeInterval(-minute * 60))
            if minute == 0 { dates.append(boundary) }
            dates.append(boundary.addingTimeInterval(1))
        }
        return dates.map { CountdownEntry(date: $0, target: target, dayStart: dayStart) }
    }
}
