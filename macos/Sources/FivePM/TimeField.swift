import AppKit
import FivePMCore
import SwiftUI

/// A time of day on quarter hours: − and + buttons around a field that takes the keyboard.
/// In the field, ↑ and ↓ move by a quarter hour, and a typed time moves to the nearest one.
struct TimeField: View {
    @Binding var time: TargetTime
    let name: String

    var body: some View {
        HStack(spacing: 4) {
            Button { time = time.snapped(-1) } label: { Image(systemName: "minus").frame(width: 22, height: 22) }
                .accessibilityLabel("\(name), \(TargetTime.step) minutes earlier")
            QuarterHourPicker(time: $time)
                .fixedSize()
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: 7).fill(Color.primary.opacity(0.06)))
                .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(Color.primary.opacity(0.15)))
                .accessibilityLabel(name)
            Button { time = time.snapped(1) } label: { Image(systemName: "plus").frame(width: 22, height: 22) }
                .accessibilityLabel("\(name), \(TargetTime.step) minutes later")
        }
        .buttonStyle(.borderless)
        .font(.system(size: 14))
    }
}

/// The system's time field, which follows the Mac's region and 24-hour setting.
private struct QuarterHourPicker: NSViewRepresentable {
    @Binding var time: TargetTime

    func makeNSView(context: Context) -> Picker {
        let picker = Picker()
        picker.datePickerStyle = .textField
        picker.datePickerElements = .hourMinute
        // The field's frame and room come from SwiftUI, since the bezel leaves the digits cramped.
        picker.isBezeled = false
        picker.isBordered = false
        picker.drawsBackground = false
        picker.focusRingType = .none
        picker.font = .monospacedDigitSystemFont(ofSize: 15, weight: .regular)
        picker.target = context.coordinator
        picker.action = #selector(Coordinator.changed)
        picker.onStep = { [binding = $time] in binding.wrappedValue = binding.wrappedValue.snapped($0) }
        return picker
    }

    func updateNSView(_ picker: Picker, context: Context) {
        context.coordinator.time = $time
        picker.onStep = { [binding = $time] in binding.wrappedValue = binding.wrappedValue.snapped($0) }
        // While typing, the field may show a time between quarter hours that stands for this one.
        if Picker.time(of: picker.dateValue).snapped() != time || !picker.isEditing {
            picker.dateValue = Picker.date(of: time)
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(time: $time) }

    @MainActor final class Coordinator: NSObject {
        var time: Binding<TargetTime>
        init(time: Binding<TargetTime>) { self.time = time }

        @objc func changed(_ picker: Picker) {
            let typed = Picker.time(of: picker.dateValue).snapped()
            if typed != time.wrappedValue { time.wrappedValue = typed }
        }
    }

    final class Picker: NSDatePicker {
        var onStep: (Int) -> Void = { _ in }
        private(set) var isEditing = false

        override func becomeFirstResponder() -> Bool {
            isEditing = super.becomeFirstResponder()
            return isEditing
        }

        override func resignFirstResponder() -> Bool {
            let resigned = super.resignFirstResponder()
            if resigned { finishEditing() }
            return resigned
        }

        override func keyDown(with event: NSEvent) {
            switch event.keyCode {
            case 126: onStep(1)  // Up arrow.
            case 125: onStep(-1)  // Down arrow.
            case 36, 76: snapDisplay()  // Return and Enter.
            default: super.keyDown(with: event)
            }
        }

        private func finishEditing() {
            isEditing = false
            snapDisplay()
        }

        /// Shows the quarter hour that a typed time stands for.
        private func snapDisplay() {
            dateValue = Self.date(of: Self.time(of: dateValue).snapped())
        }

        /// The field holds a date: a fixed day, so that clock changes never shift the time.
        static func date(of time: TargetTime) -> Date {
            Calendar.current.date(from: DateComponents(year: 2001, month: 1, day: 15, hour: time.hour, minute: time.minute))
                ?? .now
        }

        static func time(of date: Date) -> TargetTime {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            return TargetTime(hour: parts.hour ?? 0, minute: parts.minute ?? 0)
        }
    }
}

/// One letter per day, in the order of the Mac's region, to turn each day on or off.
struct WorkingDaysPicker: View {
    @Binding var days: Set<Int>
    private let calendar = Calendar.current

    var body: some View {
        HStack(spacing: 5) {
            ForEach(order, id: \.self) { weekday in
                let isOn = days.contains(weekday)
                let name = calendar.standaloneWeekdaySymbols[weekday - 1]
                Button {
                    if isOn { days.remove(weekday) } else { days.insert(weekday) }
                } label: {
                    Text(calendar.veryShortStandaloneWeekdaySymbols[weekday - 1])
                        .font(.system(size: 11, weight: .medium))
                        .frame(width: 22, height: 22)
                        .foregroundStyle(isOn ? Color.white : Color.secondary)
                        .background(Circle().fill(isOn ? Color.accentColor : Color.clear))
                        .overlay(Circle().strokeBorder(isOn ? Color.clear : Color.secondary.opacity(0.5)))
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help(name)
                .accessibilityLabel(name)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
    }

    /// Weekdays from the first day of the week in the Mac's region.
    private var order: [Int] {
        (0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }
    }
}
