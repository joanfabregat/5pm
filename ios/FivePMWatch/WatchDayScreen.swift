import FivePMCore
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
            }
            Section("Working days") {
                ForEach(order, id: \.self) { weekday in
                    Toggle(
                        Calendar.current.standaloneWeekdaySymbols[weekday - 1],
                        isOn: Binding {
                            settings.workingDays.contains(weekday)
                        } set: { isOn in
                            if isOn { settings.workingDays.insert(weekday) } else { settings.workingDays.remove(weekday) }
                        })
                }
            }
        }
        .navigationTitle("Your day")
    }

    /// Weekdays from the first day of the week in the user's region.
    private var order: [Int] { (0..<7).map { (Calendar.current.firstWeekday - 1 + $0) % 7 + 1 } }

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
