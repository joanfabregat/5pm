import FivePMCore
import FivePMKit
import SwiftUI
import WatchKit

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
                WorkingDaysPicker(days: $settings.workingDays, size: letterSize)
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            }
        }
        .navigationTitle("Your day")
    }

    /// Seven letters and the space between them, over the width of any Watch.
    private var letterSize: CGFloat { (WKInterfaceDevice.current().screenBounds.width / 8.6).rounded(.down) }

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
