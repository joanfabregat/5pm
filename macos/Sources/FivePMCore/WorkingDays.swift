import Foundation

extension Calendar {
    /// Weekdays, from 1, Sunday, to 7, Saturday, in the order of the user's region.
    public var weekdaysInOrder: [Int] { (0..<7).map { (firstWeekday - 1 + $0) % 7 + 1 } }

    /// Working days in a few words, such as "Mon to Fri".
    public func summary(ofWorkingDays days: Set<Int>) -> String {
        let order = weekdaysInOrder
        let places = order.indices.filter { days.contains(order[$0]) }
        guard let first = places.first, let last = places.last else { return "No days" }
        let name = { (place: Int) in shortStandaloneWeekdaySymbols[order[place] - 1] }
        if places.count == 7 { return "Every day" }
        if places.count > 2, last - first == places.count - 1 { return "\(name(first)) to \(name(last))" }
        return places.count > 3 ? "\(places.count) days" : places.map(name).joined(separator: ", ")
    }
}
