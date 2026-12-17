import FivePMCore
import SwiftUI

/// The window's content: the countdown, and a button when there is an update.
struct MainView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var updater: Updater
    let openSettings: () -> Void

    var body: some View {
        ZStack(alignment: .top) {
            CountdownView(settings: settings, openSettings: openSettings)
            WindowDragArea().frame(height: 40)
            if let version = updater.availableVersion {
                updateButton(version).frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .background { if #available(macOS 26, *) { Palette.glassScrim.opacity(settings.scrimOpacity) } }
    }

    private func updateButton(_ version: String) -> some View {
        HoverButton(action: updater.installUpdate) { hovering in
            Text("Update")
                .font(SpaceGrotesk.font(size: 12, weight: 500))
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .frame(height: 21)
                .background(Palette.blue.opacity(hovering ? 0.8 : 1), in: .capsule)
        }
        .help("Update to 5pm \(version)")
        .padding([.top, .trailing], 9)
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
