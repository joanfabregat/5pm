import AppKit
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
    static func prepare(settings: SettingsStore, defaults: UserDefaults = .standard) -> Bool {
        if let needs = defaults.object(forKey: key) as? Bool { return needs }
        let keys = [
            "targetHour", "dayStartHour", "countsOvertime", "workingDays", "workingDaysOnly", "notifiesAtTarget",
            "warningMinutes", "syncsWithICloud", "mode", "showInMenuBar", "alwaysOnTop", "transparency",
            "menuBarIcon", "menuBarTime", "menuBarColors",
        ]
        let isNew = keys.allSatisfy { settings.defaults.object(forKey: $0) == nil }
        defaults.set(isNew, forKey: key)
        // A likelier start than every day, on a screen that shows it and lets the user change it.
        if isNew { settings.suggest { $0.workingDays = SettingsStore.weekdays() } }
        return isNew
    }
}

/// The welcome, in a window of its own. Closing it counts as done.
final class WelcomeWindow: NSWindow {
    init(settings: SettingsStore, notifier: Notifier, cloud: CloudSync, finish: @escaping () -> Void) {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 480, height: 560),
            styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        isRestorable = false
        titlebarAppearsTransparent = true
        titleVisibility = .hidden
        isMovableByWindowBackground = true
        title = "Welcome to 5pm"
        contentView = NSHostingView(
            rootView: WelcomeView(settings: settings, notifier: notifier, cloud: cloud, finish: finish))
    }

    /// Escape doesn't close it: the welcome is short, and only the last step says how the app will show.
    override func cancelOperation(_ sender: Any?) {}
}

/// Three steps with the basic settings. Changes apply at once.
private struct WelcomeView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var notifier: Notifier
    let finish: () -> Void
    @StateObject private var restore: WelcomeRestore
    @State private var step = Step.day
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private enum Step: Int, CaseIterable { case day, look, notifications }

    // The colours of the icon, which are also the iPhone's Golden hour.
    private static let sky = LinearGradient(
        colors: [rgb(0xF2A455), rgb(0xF7BB78)], startPoint: .top, endPoint: .bottom)
    private static let sea = rgb(0x4B2545)
    private static let ink = rgb(0x3F1D3A)
    private static let card = rgb(0xFACB97)
    private static let glow = rgb(0xFFE3A3)
    private static let sun = rgb(0xFFF0C4)
    private static let face = rgb(0x7A3B69)
    private static let sunSize: CGFloat = 120

    init(settings: SettingsStore, notifier: Notifier, cloud: CloudSync, finish: @escaping () -> Void) {
        self.settings = settings
        self.notifier = notifier
        self.finish = finish
        _restore = StateObject(wrappedValue: WelcomeRestore(settings: settings, cloud: cloud))
    }

    var body: some View {
        VStack(spacing: 0) {
            content
                .padding(.horizontal, 32)
                .padding(.top, 44)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .id(step)
                .transition(.opacity)
                .zIndex(1)  // Over the sun.
            bottom
        }
        .frame(width: 480, height: 560)
        .background(Self.sky)
        .foregroundStyle(Self.ink)
        .tint(Self.sea)
        .accentColor(Self.sea)
        .environment(\.colorScheme, .light)
        .task { restore.look() }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: restore.found)
    }

    // MARK: Steps

    @ViewBuilder
    private var content: some View {
        switch step {
        case .day:
            if let saved = restore.found {
                page("Welcome back", "Your workday, from iCloud. Change anything before you go on.") {
                    dayCard
                    Label("\(saved.source) Stays in sync with your other devices.", systemImage: "icloud")
                        .font(.callout)
                }
            } else {
                page("Welcome to 5pm", "A countdown to the end of your workday. When do you work?") { dayCard }
            }
        case .look:
            page("How should 5pm show?", "Just for this Mac. Widgets work either way.") {
                ModePicker(mode: $settings.mode, target: settings.target)
            }
        case .notifications:
            page(
                "Notifications",
                restore.found == nil ? "Both are off unless you turn them on." : "As in iCloud. Change them if you like."
            ) {
                card {
                    row("Notify at \(settings.target.label)") {
                        Toggle("Notify at \(settings.target.label)", isOn: $settings.notifiesAtTarget).labelsHidden()
                    }
                    Divider()
                    row("Warn before") {
                        Picker("Warn before", selection: $settings.warningMinutes) {
                            Text("Never").tag(0)
                            ForEach([5, 10, 15, 30, 60], id: \.self) { Text("\($0) minutes") }
                        }
                        .labelsHidden()
                        .fixedSize()
                    }
                }
                Text("They arrive even when 5pm is closed. Change any of this in Settings.")
                    .font(.callout)
            }
        }
    }

    private var dayCard: some View {
        card {
            row("Day starts at") { TimeField(time: $settings.dayStart, name: "Day starts at") }
            Divider()
            row("Day ends at") { TimeField(time: $settings.target, name: "Day ends at") }
            Divider()
            row("Count overtime", "Goes negative after the end, until midnight") {
                Toggle("Count overtime", isOn: $settings.countsOvertime).labelsHidden()
            }
            Divider()
            row("Working days") { WorkingDaysPicker(days: $settings.workingDays) }
        }
    }

    /// A label on the left, with a detail below it, and its control on the right.
    private func row(
        _ title: LocalizedStringKey, _ detail: LocalizedStringKey? = nil, @ViewBuilder control: () -> some View
    ) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if let detail { Text(detail).font(.callout).foregroundStyle(Self.ink.opacity(0.7)) }
            }
            Spacer(minLength: 12)
            control()
        }
        .toggleStyle(.switch)
    }

    private func page(
        _ title: LocalizedStringKey, _ text: LocalizedStringKey, @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(SpaceGrotesk.font(size: 30, weight: 700))
                    .accessibilityAddTraits(.isHeader)
                Text(text).font(.title3)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.bottom, 4)
            content()
        }
    }

    private func card(@ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 10, content: content)
            .padding(14)
            .background(Self.card, in: .rect(cornerRadius: 14, style: .continuous))
    }

    // MARK: The sea

    /// The buttons, in the sea. The sun goes down behind it, a little with every step.
    private var bottom: some View {
        VStack(alignment: .trailing, spacing: 12) {
            if step == .notifications, asksForPermission {
                Label("You’ll be asked to allow notifications.", systemImage: "bell")
                    .font(.callout)
                    .foregroundStyle(Self.glow)
            }
            HStack(spacing: 14) {
                HStack(spacing: 7) {
                    ForEach(Step.allCases, id: \.self) { other in
                        Circle()
                            .fill(Self.glow.opacity(other == step ? 1 : 0.35))
                            .frame(width: 7, height: 7)
                    }
                }
                .accessibilityElement()
                .accessibilityLabel("Step \(step.rawValue + 1) of \(Step.allCases.count)")
                Spacer()
                if let previous = Step(rawValue: step.rawValue - 1) {
                    Button("Back") { go(to: previous) }
                        .foregroundStyle(Self.glow)
                } else if restore.found != nil {
                    Button("Start fresh") { restore.startFresh() }
                        .foregroundStyle(Self.glow)
                }
                Button {
                    if step == .day {
                        restore.accept()
                        restore.stopLooking()
                    }
                    if let next = Step(rawValue: step.rawValue + 1) { go(to: next) } else { finish() }
                } label: {
                    Text(buttonTitle)
                        .fontWeight(.semibold)
                        .foregroundStyle(Self.sea)
                        .padding(.horizontal, 18)
                        .frame(height: 34)
                        .background(Self.glow, in: .capsule)
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .buttonStyle(.plain)
        .font(.system(size: 14))
        .padding(.horizontal, 24)
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity)
        .background(Self.sea)
        .background(alignment: .top) {
            IconSun(sun: Self.sun, face: Self.face)
                .frame(width: Self.sunSize, height: Self.sunSize)
                .offset(y: -Self.sunSize * [0.62, 0.45, 0.28][step.rawValue])
        }
    }

    private var buttonTitle: LocalizedStringKey {
        if step == .notifications { return "Start the countdown" }
        return step == .day && restore.found != nil ? "Use these settings" : "Continue"
    }

    /// Whether macOS will ask for permission at the end: a notification is on, and this Mac hasn't been asked yet.
    private var asksForPermission: Bool { notifier.permission == .undecided && !settings.reminders.isEmpty }

    private func go(to step: Step) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) { self.step = step }
    }
}

private func rgb(_ hex: Int) -> Color {
    Color(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
}
