import Foundation
import Testing
@testable import FivePMCore

@Test(arguments: [
    (2, [2, 3, 4, 5, 6], "Mon to Fri"), (1, [2, 3, 4, 5, 6], "Mon to Fri"), (2, [1, 6, 7], "Fri to Sun"),
    (1, [1, 7], "Sun, Sat"), (2, [1, 7], "Sat, Sun"), (2, [2, 4, 6], "Mon, Wed, Fri"), (2, [2, 3, 5, 6], "4 days"),
    (2, [4], "Wed"), (1, Array(1...7), "Every day"), (2, [], "No days"),
])
func summarizesWorkingDays(firstWeekday: Int, days: [Int], summary: String) {
    var calendar = Calendar(identifier: .gregorian)
    calendar.locale = Locale(identifier: "en_US")
    calendar.firstWeekday = firstWeekday
    #expect(calendar.summary(ofWorkingDays: Set(days)) == summary)
}
