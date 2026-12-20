import FivePMCore
import FivePMKit
import FivePMWidgetUI
import SwiftUI

/// Whether the welcome still has to show.
enum Welcome {
    static let key = "needsWelcome"

    /// Decides once, at the first launch that knows about the welcome: people who already changed a setting go
    /// without. It stays due until the last step, also when the app quits before that.
    @MainActor
    static func prepare(settings: SettingsStore, defaults: UserDefaults = .standard) {
        guard defaults.object(forKey: key) == nil else { return }
        let shared = [
            "targetHour", "dayStartHour", "countsOvertime", "workingDays", "workingDaysOnly", "notifiesAtTarget",
            "warningMinutes", "syncsWithICloud",
        ]
        let isNew = shared.allSatisfy { settings.defaults.object(forKey: $0) == nil }
            && [ScreenDesign.key, SkyTheme.key, LiveActivities.key].allSatisfy { defaults.object(forKey: $0) == nil }
        defaults.set(isNew, forKey: key)
        guard isNew else { return }
        defaults.set(SkyTheme.forNewUsers.rawValue, forKey: SkyTheme.key)
        // A likelier start than every day, on a screen that shows it and lets the user change it.
        settings.suggest { $0.workingDays = SettingsStore.weekdays() }
    }
}

/// Three steps with the basic settings, the first time the app opens. Changes apply at once, and every step can
/// be left as it is.
struct WelcomeScreen: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var notifier: Notifier
    let finish: () -> Void
    @StateObject private var restore: WelcomeRestore

    private enum Step: Int, CaseIterable { case day, screen, extras }

    @State private var step = Step.day
    @AppStorage(ScreenDesign.key) private var design = ScreenDesign.arc
    @AppStorage(SkyTheme.key) private var theme = SkyTheme.forNewUsers
    @AppStorage(LiveActivities.key) private var showsLiveActivity = false
    @Environment(\.horizontalSizeClass) private var width
    @Environment(\.verticalSizeClass) private var height
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var titleHasFocus: Bool

    init(settings: SettingsStore, notifier: Notifier, cloud: CloudSync, finish: @escaping () -> Void) {
        self.settings = settings
        self.notifier = notifier
        self.finish = finish
        _restore = StateObject(wrappedValue: WelcomeRestore(settings: settings, cloud: cloud))
    }

    private var palette: SkyPalette { theme.palette }
    private var isTablet: Bool { width == .regular && height == .regular }
    // Larger on an iPad.
    private var sunSize: CGFloat { isTablet ? 260 : 150 }
    private var maxWidth: CGFloat { isTablet ? 620 : 440 }
    private var buttonHeight: CGFloat { isTablet ? 68 : 54 }

    var body: some View {
        VStack(spacing: 0) {
            GeometryReader { geometry in
                ScrollView {
                    content(height: geometry.size.height)
                        .frame(maxWidth: maxWidth, alignment: .leading)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 32)
                        // At the top of an iPhone, and in the middle of an iPad.
                        .frame(
                            maxWidth: .infinity, minHeight: isTablet ? geometry.size.height : nil)
                        .id(step)
                        .transition(.opacity)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .zIndex(1)  // Over the sun.
            bottom
        }
        .background(palette.sky.ignoresSafeArea())
        .foregroundStyle(palette.ink)
        // What the working days and the previews of the designs use for what is selected.
        .accentColor(palette.accent)
        .preferredColorScheme(palette.colorScheme)
        .dynamicTypeSize((isTablet ? .xxxLarge : .xSmall)...)
        // The notifications step says when the system will ask.
        .task { restore.look() }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: restore.found)
    }

    // MARK: Steps

    @ViewBuilder
    private func content(height: CGFloat) -> some View {
        switch step {
        case .day:
            if let saved = restore.found {
                page("Welcome back", "Your workday, from iCloud. Change anything before you go on.") {
                    dayCards
                    Label {
                        Text("\(saved.source) Stays in sync with your other devices.")
                    } icon: {
                        Image(systemName: "icloud")
                    }
                    .font(.subheadline)
                }
            } else {
                page("Welcome to 5pm", "A countdown to the end of your workday. When do you work?") { dayCards }
            }
        case .screen:
            page("Pick your screen", "Both follow the sun through your day. Just for this \(Device.name).") {
                card { ThemePicker(selection: $theme, size: isTablet ? 60 : 40).padding(.vertical, 14) }
                DesignPicker(
                    settings: settings, theme: theme, selection: $design,
                    // Both the previews and what is above them have to fit.
                    width: isTablet ? min(230, max(120, (height - 420) / 2.17)) : 120)
                    .padding(.top, 8)
            }
        case .extras:
            page("Outside the app", restore.found == nil
                ? "Both are optional, and off unless you turn them on."
                : "Notifications as in iCloud. The Live Activity is just for this \(Device.name).")
            {
                card {
                    Toggle(isOn: $settings.notifiesAtTarget) {
                        label("Notify at \(settings.target.label)", "When your day is over")
                    }
                    .padding(.vertical, 12)
                    Divider()
                    Toggle(isOn: $showsLiveActivity) {
                        label("Live Activity", "The time left on the Lock Screen and in the Dynamic Island")
                    }
                    .padding(.vertical, 12)
                }
                .tint(palette.accent)
                Text("You can also add 5pm widgets to your Home Screen and Lock Screen. Change any of this in Settings.")
                    .font(.subheadline)
            }
        }
    }

    private var dayCards: some View {
        Group {
            card {
                TimeRow(title: "Day starts at", palette: palette, time: $settings.dayStart)
                Divider()
                TimeRow(title: "Day ends at", palette: palette, time: $settings.target)
            }
            card {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Working days")
                    WorkingDaysPicker(days: $settings.workingDays, size: isTablet ? 58 : 36)
                        .frame(maxWidth: .infinity)
                }
                .padding(.vertical, 14)
            }
        }
    }

    private func page(
        _ title: LocalizedStringKey, _ text: LocalizedStringKey, @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(SpaceGrotesk.font(size: isTablet ? 56 : 34, weight: 700))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($titleHasFocus)
                Text(text)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.bottom, 8)
            content()
        }
    }

    private func card(@ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 0, content: content)
            .padding(.horizontal, 16)
            .background(palette.card, in: .rect(cornerRadius: 20, style: .continuous))
    }

    private func label(_ title: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
            Text(detail).font(.footnote)
        }
    }

    // MARK: The sea

    /// The steps and the button, in the sea. The sun goes down behind it, a little with every step.
    private var bottom: some View {
        VStack(spacing: 18) {
            HStack(spacing: 8) {
                ForEach(Step.allCases, id: \.self) { other in
                    Circle()
                        .fill(palette.glow.opacity(other == step ? 1 : 0.35))
                        .frame(width: 8, height: 8)
                }
            }
            .accessibilityElement()
            .accessibilityLabel("Step \(step.rawValue + 1) of \(Step.allCases.count)")
            if step == .extras, asksForPermission {
                Label("You’ll be asked to allow notifications.", systemImage: "bell")
                    .font(.subheadline)
                    .foregroundStyle(palette.glow)
            }
            HStack(spacing: 12) {
                if let previous = Step(rawValue: step.rawValue - 1) {
                    Button { go(to: previous) } label: {
                        Image(systemName: "chevron.left")
                            .font(.headline)
                            .foregroundStyle(palette.glow)
                            .frame(width: buttonHeight, height: buttonHeight)
                            .background(palette.glow.opacity(0.15), in: .circle)
                    }
                    .accessibilityLabel("Back")
                }
                Button {
                    if step == .day {
                        restore.accept()
                        restore.stopLooking()
                    }
                    if let next = Step(rawValue: step.rawValue + 1) {
                        go(to: next)
                    } else {
                        // Asks now, if a notification is on.
                        notifier.defersPermission = false
                        finish()
                    }
                } label: {
                    Text(step == .extras ? "Start the countdown" : isRestoring ? "Use these settings" : "Continue")
                        .font(.headline)
                        .foregroundStyle(palette.onGlow)
                        .frame(maxWidth: .infinity, minHeight: buttonHeight)
                        .background(palette.glow, in: .capsule)
                }
            }
            .buttonStyle(.plain)
            .frame(maxWidth: maxWidth)
            if isRestoring {
                Button("Start fresh") {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.35)) { restore.startFresh() }
                }
                .font(.headline)
                .foregroundStyle(palette.glow)
                .padding(.top, -6)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 22)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity)
        .background(palette.sea.ignoresSafeArea())
        .background(alignment: .top) {
            IconSun(sun: palette.sun, face: palette.face)
                .frame(width: sunSize, height: sunSize)
                .offset(y: -sunSize * [0.62, 0.45, 0.28][step.rawValue])
        }
    }

    /// Settings from iCloud, waiting for the user to take them.
    private var isRestoring: Bool { step == .day && restore.found != nil }

    /// Whether the system will ask for permission at the end: a notification is on, and this device hasn't been
    /// asked yet.
    private var asksForPermission: Bool {
        notifier.permission == .undecided && !settings.reminders.isEmpty
    }

    private func go(to step: Step) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.35)) { self.step = step }
        titleHasFocus = true
    }
}

/// A quarter hour of the day, from a menu.
private struct TimeRow: View {
    let title: LocalizedStringKey
    let palette: SkyPalette
    @Binding var time: TargetTime

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Menu {
                Picker(title, selection: $time) {
                    ForEach(TargetTime.choices, id: \.self) { Text($0.label) }
                }
            } label: {
                Text(time.label)
                    .fontWeight(.medium)
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(palette.accent, in: .rect(cornerRadius: 10, style: .continuous))
            }
            .accessibilityLabel(title)
            .accessibilityValue(time.label)
        }
        .padding(.vertical, 10)
    }
}
