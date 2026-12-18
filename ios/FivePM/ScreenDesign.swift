import FivePMCore
import FivePMWidgetUI
import SwiftUI

/// How the countdown screen looks. Each device keeps its own choice.
enum ScreenDesign: String, CaseIterable {
    /// The time over the day's arc, with the sea under its horizon.
    case arc
    /// The Sunset widget's scene: the sun goes down into the sea as the day ends.
    case sunset

    var name: LocalizedStringKey {
        switch self {
        case .arc: "Arc"
        case .sunset: "Sunset"
        }
    }

    static let key = "screenDesign"
}

/// The time left in the sky of the Sunset widget's scene.
struct SunsetLayout: View {
    @ObservedObject var settings: SettingsStore
    let date: Date

    var body: some View {
        let countdown = Countdown(to: settings.target, from: date, overtime: settings.countsOvertime)
        GeometryReader { geometry in
            let size = geometry.size
            let digits = min(max(64, size.width * (countdown.isOvertime ? 0.25 : 0.29)), 200)
            VStack(alignment: .leading, spacing: 8) {
                Text(countdown.label)
                    .font(SpaceGrotesk.font(size: digits, weight: 700, tabularDigits: true))
                    .tracking(digits * -0.025)
                    .foregroundStyle(.white)
                Text(settings.workingDays.contains(Calendar.current.component(.weekday, from: date)) ? countdown.caption : "Day off")
                    .font(SpaceGrotesk.font(size: digits * 0.19, weight: 400))
                    .foregroundStyle(Color(red: 1, green: 0.945, blue: 0.89))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .accessibilityElement(children: .combine)
            .padding(.horizontal, 28)
            .padding(.top, size.height * 0.1)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background {
                SunsetScene(date: date, target: settings.target, dayStart: settings.dayStart)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
            }
        }
    }
}
