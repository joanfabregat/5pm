import FivePMCore
import FivePMKit
import SwiftUI

/// The hours, overtime and the working days.
struct WatchDayScreen: View {
    @ObservedObject var settings: SettingsStore

    var body: some View {
        List {
            Section {
                time("Target time", $settings.target)
                time("Day starts at", $settings.dayStart)
                Toggle(isOn: $settings.countsOvertime) {
                    Text("Count overtime")
                    Text("Until midnight")
                }
                .tint(.accentColor)
                WorkingDaysRow(days: $settings.workingDays)
            }
        }
        .navigationTitle("Your day")
    }

    private func time(_ title: LocalizedStringKey, _ time: Binding<TargetTime>) -> some View {
        NavigationLink {
            // One wheel of quarter hours, for the crown.
            Picker(title, selection: time) {
                ForEach(TargetTime.choices, id: \.self) { Text($0.label).font(.title3) }
            }
            .pickerStyle(.wheel)
            .labelsHidden()
            .navigationTitle(Text(title))
        } label: {
            VStack(alignment: .leading) {
                Text(title)
                Text(time.wrappedValue.label).foregroundStyle(.secondary)
            }
        }
    }
}

/// The working days in words, and a bar per day, in the order of the user's region, to turn each day on or off.
private struct WorkingDaysRow: View {
    @Binding var days: Set<Int>
    private let calendar = Calendar.current

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            VStack(alignment: .leading) {
                Text("Working days")
                Text(calendar.summary(ofWorkingDays: days)).foregroundStyle(.secondary)
            }
            HStack(spacing: 0) {
                ForEach(calendar.weekdaysInOrder, id: \.self) { bar($0) }
            }
            // The bars' own space, so that they line up with the text.
            .padding(.horizontal, -2)
        }
        .padding(.vertical, 4)
    }

    private func bar(_ weekday: Int) -> some View {
        let isOn = days.contains(weekday)
        return Button {
            if isOn { days.remove(weekday) } else { days.insert(weekday) }
        } label: {
            VStack(spacing: 2) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(isOn ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.quaternary))
                    .frame(height: 30)
                Text(calendar.veryShortStandaloneWeekdaySymbols[weekday - 1])
                    .font(.caption2)
                    .foregroundStyle(isOn ? .primary : .secondary)
            }
            .padding(.horizontal, 2)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(calendar.standaloneWeekdaySymbols[weekday - 1])
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
