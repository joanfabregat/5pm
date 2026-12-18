import SwiftUI

/// One letter per day, in the order of the user's region, to turn each day on or off.
public struct WorkingDaysPicker: View {
    @Binding var days: Set<Int>
    let size: CGFloat
    private let calendar = Calendar.current

    public init(days: Binding<Set<Int>>, size: CGFloat = 22) {
        _days = days
        self.size = size
    }

    public var body: some View {
        HStack(spacing: size * 0.23) {
            ForEach(order, id: \.self) { weekday in
                let isOn = days.contains(weekday)
                let name = calendar.standaloneWeekdaySymbols[weekday - 1]
                Button {
                    if isOn { days.remove(weekday) } else { days.insert(weekday) }
                } label: {
                    Text(calendar.veryShortStandaloneWeekdaySymbols[weekday - 1])
                        .font(.system(size: size / 2, weight: .medium))
                        .frame(width: size, height: size)
                        .foregroundStyle(isOn ? Color.white : Color.secondary)
                        .background(Circle().fill(isOn ? Color.accentColor : Color.clear))
                        .overlay(Circle().strokeBorder(isOn ? Color.clear : Color.secondary.opacity(0.5)))
                        #if os(watchOS)
                        // Easier to hit on a small screen.
                        .padding(.vertical, size * 0.4)
                        .contentShape(.rect)
                        #else
                        .contentShape(Circle())
                        #endif
                }
                .buttonStyle(.plain)
                .help(name)
                .accessibilityLabel(name)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }

    /// Weekdays from the first day of the week in the user's region.
    private var order: [Int] {
        (0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }
    }
}
