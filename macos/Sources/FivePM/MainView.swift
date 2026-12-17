import FivePMCore
import SwiftUI

@MainActor
final class Navigation: ObservableObject {
    @Published var showsSettings = false
}

/// The window's content: the countdown or the settings, under the update banner.
struct MainView: View {
    let settings: SettingsStore
    @ObservedObject var navigation: Navigation
    @ObservedObject var updater: Updater

    var body: some View {
        ZStack(alignment: .top) {
            if navigation.showsSettings {
                SettingsView(settings: settings, updater: updater) { navigation.showsSettings = false }
            } else {
                CountdownView(settings: settings) { navigation.showsSettings = true }
            }
            WindowDragArea().frame(height: 40)
            if let version = updater.availableVersion { updateBanner(version) }
        }
        .background { if #available(macOS 26, *) { Palette.glassScrim } }
    }

    private func updateBanner(_ version: String) -> some View {
        HStack(spacing: 8) {
            Text("v\(version) available")
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
            HoverButton(action: updater.installUpdate) { hovering in
                bannerLabel("Update", opacity: hovering ? 0.3 : 0.2)
            }
            HoverButton(action: updater.dismissUpdate) { hovering in
                bannerLabel("Later", opacity: hovering ? 0.2 : 0)
            }
        }
        .font(SpaceGrotesk.font(size: 12, weight: 400))
        .lineLimit(1)
        .foregroundStyle(.white)
        .padding(.leading, 80)  // Clears the traffic lights.
        .padding(.trailing, 12)
        .frame(height: 32)
        .background(Palette.blue.allowsHitTesting(false))
    }

    private func bannerLabel(_ title: String, opacity: Double) -> some View {
        Text(title)
            .padding(.horizontal, 8)
            .frame(height: 20)
            .background(.white.opacity(opacity), in: .rect(cornerRadius: 4))
            .fixedSize()
    }
}

struct CountdownView: View {
    @ObservedObject var settings: SettingsStore
    let openSettings: () -> Void

    /// Just after the start of every minute. The reference date is on a minute boundary.
    private let everyMinute = PeriodicTimelineSchedule(from: Date(timeIntervalSinceReferenceDate: 0.1), by: 60)

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let digits = min(max(64, min(size.height * 0.45, size.width * 0.32)), 224)
            let subtitle = min(max(14, min(size.height * 0.08, size.width * 0.055)), 32)
            VStack(spacing: 4) {
                TimelineView(everyMinute) { context in
                    Text(Countdown(to: settings.target, from: context.date).label)
                        .font(SpaceGrotesk.font(size: digits, weight: 700, tabularDigits: true))
                        .tracking(digits * -0.025)
                        .foregroundStyle(Palette.primary)
                        .frame(height: digits)
                }
                Text("until \(settings.target.label)")
                    .font(SpaceGrotesk.font(size: subtitle, weight: 400))
                    .foregroundStyle(Palette.secondary)
                    .frame(height: subtitle * 1.5)
            }
            .fixedSize()
            .frame(width: size.width, height: size.height)
        }
        .overlay(alignment: .bottomTrailing) {
            HoverButton(action: openSettings) { hovering in
                Image(nsImage: .gear)
                    .foregroundStyle(hovering ? Palette.secondaryHover : Palette.secondary)
                    .padding(8)
                    .background(hovering ? Palette.hoverFill : .clear, in: .rect(cornerRadius: 8))
            }
            .help("Settings")
            .accessibilityLabel("Settings")
            .padding(12)
        }
    }
}
