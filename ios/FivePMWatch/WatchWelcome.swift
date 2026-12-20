import FivePMCore
import FivePMKit
import FivePMWidgetUI
import SwiftUI

/// Whether the welcome still has to show on this Watch.
enum WatchWelcomeState {
    static let key = "needsWelcome"

    /// Decides once: people who already changed a setting go without. Called before anything sets a default.
    @MainActor
    static func prepare(settings: SettingsStore, defaults: UserDefaults = .standard) -> Bool {
        if let needs = defaults.object(forKey: key) as? Bool { return needs }
        let shared = [
            "targetHour", "dayStartHour", "countsOvertime", "workingDays", "workingDaysOnly", "notifiesAtTarget",
            "warningMinutes", "syncsWithICloud",
        ]
        let isNew = shared.allSatisfy { settings.defaults.object(forKey: $0) == nil }
            && [ScreenDesign.key, SkyTheme.key].allSatisfy { defaults.object(forKey: $0) == nil }
        defaults.set(isNew, forKey: key)
        return isNew
    }
}

/// The welcome on a Watch without 5pm on its iPhone: settings from iCloud or a new workday, the screen, and the
/// notifications. A step per screen, as a Watch has little room.
struct WatchWelcome: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var notifier: Notifier
    let finish: () -> Void
    @StateObject private var restore: WelcomeRestore
    @AppStorage(SkyTheme.key) private var theme = SkyTheme.forNewUsers
    @State private var step = Step.day

    private enum Step: CaseIterable { case day, days, screen, notifications }

    init(settings: SettingsStore, notifier: Notifier, cloud: CloudSync, finish: @escaping () -> Void) {
        self.settings = settings
        self.notifier = notifier
        self.finish = finish
        _restore = StateObject(wrappedValue: WelcomeRestore(settings: settings, cloud: cloud))
    }

    private var palette: SkyPalette { theme.palette }
    /// Settings from iCloud have their days already: one step less.
    private var steps: [Step] { restore.found == nil ? Step.allCases : [.day, .screen, .notifications] }

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        content
                        Spacer(minLength: 0)
                        // Down to the sea, which hides its lower half.
                        IconSun(sun: palette.sun, face: palette.face)
                            .frame(width: 34, height: 34)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 14)
                            .padding(.bottom, -15)
                    }
                    .frame(maxWidth: .infinity, minHeight: geometry.size.height, alignment: .topLeading)
                    .padding(.horizontal, 4)
                    .id(step)
                }
            }
            // Always in sight, with the content scrolling above it.
            .safeAreaInset(edge: .bottom, spacing: 0) { bottom }
            // The sea reaches the bottom edge, and the button stays clear of the rounded corners.
            .ignoresSafeArea(edges: .bottom)
            .scrollBounceBehavior(.basedOnSize)
            .background(palette.sky.ignoresSafeArea())
            .foregroundStyle(palette.ink)
            .accentColor(palette.accent)
            .tint(palette.accent)
            .environment(\.colorScheme, palette.colorScheme)
        }
        .task {
            restore.look()
            // For the note on the last step. The notifications may not have started yet.
            await notifier.readPermission()
        }
        .animation(.easeInOut(duration: 0.3), value: restore.found)
    }

    // MARK: Steps

    @ViewBuilder
    private var content: some View {
        switch step {
        case .day:
            if let saved = restore.found {
                title("Welcome back")
                Text("\(settings.dayStart.label) – \(settings.target.label)")
                Text(Calendar.current.summary(ofWorkingDays: settings.workingDays))
                Label(saved.source, systemImage: "icloud").font(.footnote)
            } else {
                title("Welcome to 5pm")
                Text("When do you work?").font(.footnote)
                card {
                    timeRow("Day ends at", $settings.target)
                    timeRow("Day starts at", $settings.dayStart)
                }
            }
        case .days:
            title("Your week")
            WorkingDaysRow(days: $settings.workingDays)
        case .screen:
            title("Your screen")
            WatchDesignPicker(settings: settings).frame(maxWidth: .infinity)
        case .notifications:
            title("Notifications")
            card {
                Toggle("Notify at \(settings.target.label)", isOn: $settings.notifiesAtTarget)
                    .padding(.vertical, 6)
            }
            if notifier.permission == .undecided, !settings.reminders.isEmpty {
                Text("This Watch will ask to allow them.").font(.footnote)
            }
        }
    }

    private func title(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(SpaceGrotesk.font(size: 19, weight: 700))
            .accessibilityAddTraits(.isHeader)
    }

    private func card(@ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 0, content: content)
            .padding(.horizontal, 10)
            .background(palette.card, in: .rect(cornerRadius: 12, style: .continuous))
    }

    private func timeRow(_ title: LocalizedStringKey, _ time: Binding<TargetTime>) -> some View {
        NavigationLink {
            // One wheel of quarter hours, for the crown.
            Picker(title, selection: time) {
                ForEach(TargetTime.choices, id: \.self) { Text($0.label).font(.title3) }
            }
            .pickerStyle(.wheel)
            .labelsHidden()
            .navigationTitle(Text(title))
        } label: {
            HStack {
                Text(title)
                Spacer()
                Text(time.wrappedValue.label)
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(palette.accent, in: .rect(cornerRadius: 6))
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }

    // MARK: The sea

    /// The button, in the sea.
    private var bottom: some View {
        VStack(spacing: 4) {
            Button(buttonTitle) {
                if step == .day {
                    restore.accept()
                    restore.stopLooking()
                }
                let index = steps.firstIndex(of: step) ?? 0
                if index + 1 < steps.count {
                    withAnimation(.easeInOut(duration: 0.3)) { step = steps[index + 1] }
                } else {
                    notifier.defersPermission = false
                    finish()
                }
            }
            .font(.headline)
            .foregroundStyle(palette.onGlow)
            .frame(maxWidth: .infinity, minHeight: 34)
            .background(palette.glow, in: .capsule)
            .buttonStyle(.plain)
            if step == .day, restore.found != nil {
                Button("Start fresh") { restore.startFresh() }
                    .font(.footnote)
                    .foregroundStyle(palette.glow)
                    .buttonStyle(.plain)
                    .padding(.top, 2)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 16, topTrailingRadius: 16, style: .continuous)
                .fill(palette.sea)
                .ignoresSafeArea(edges: .bottom))
    }

    private var buttonTitle: LocalizedStringKey {
        if step == .notifications { return "Start" }
        return step == .day && restore.found != nil ? "Use these" : "Next"
    }
}
