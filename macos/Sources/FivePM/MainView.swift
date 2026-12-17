import FivePMCore
import SwiftUI

/// The window's content: the countdown, under the update banner.
struct MainView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var updater: Updater
    let openSettings: () -> Void

    var body: some View {
        ZStack(alignment: .top) {
            CountdownView(settings: settings, openSettings: openSettings)
            WindowDragArea().frame(height: 40)
            if let version = updater.availableVersion { updateBanner(version) }
        }
        .background { if #available(macOS 26, *) { Palette.glassScrim.opacity(settings.scrimOpacity) } }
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

private extension SettingsStore {
    /// A window kept on top covers other work, so it lets more of it through.
    var scrimOpacity: Double { (1 - transparency) * (alwaysOnTop ? 0.5 : 1) }
}

struct CountdownView: View {
    @ObservedObject var settings: SettingsStore
    let openSettings: () -> Void

    /// Grey fades out over the backgrounds that clearer glass lets through.
    private var secondaryColor: Color {
        if #available(macOS 26, *), settings.scrimOpacity < 0.5 { return Palette.primary }
        return Palette.secondary
    }

    /// Just after the start of every minute. The reference date is on a minute boundary.
    private let everyMinute = PeriodicTimelineSchedule(from: Date(timeIntervalSinceReferenceDate: 0.1), by: 60)

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let subtitle = min(max(14, min(size.height * 0.08, size.width * 0.055)), 32)
            TimelineView(everyMinute) { context in
                let countdown = Countdown(
                    to: settings.target, from: context.date, overtime: settings.countsOvertime)
                // Overtime is narrower, to leave room for the minus sign.
                let digits = min(
                    max(64, min(size.height * 0.45, size.width * (countdown.isOvertime ? 0.27 : 0.32))), 224)
                VStack(spacing: 4) {
                    Text(countdown.label)
                        .font(SpaceGrotesk.font(size: digits, weight: 700, tabularDigits: true))
                        .tracking(digits * -0.025)
                        .foregroundStyle(Palette.primary)
                        .frame(height: digits)
                    Text(countdown.caption)
                        .font(SpaceGrotesk.font(size: subtitle, weight: 400))
                        .foregroundStyle(secondaryColor)
                        .frame(height: subtitle * 1.5)
                }
            }
            .fixedSize()
            .frame(width: size.width, height: size.height)
        }
        .overlay(alignment: .bottomTrailing) {
            HoverButton(action: openSettings) { hovering in
                Image(nsImage: .gear)
                    .foregroundStyle(hovering ? Palette.secondaryHover : secondaryColor)
                    .padding(8)
                    .background(hovering ? Palette.hoverFill : .clear, in: .rect(cornerRadius: 8))
            }
            .help("Settings")
            .accessibilityLabel("Settings")
            .padding(12)
        }
    }
}
