import FivePMCore
import SwiftUI

/// Edits a draft of the settings: Done or Return saves it, Escape discards it.
struct SettingsView: View {
    @MainActor
    private final class Draft: ObservableObject {
        @Published var target: TargetTime
        @Published var alwaysOnTop: Bool
        @Published var showInMenuBar: Bool

        init(_ settings: SettingsStore) {
            target = settings.target
            alwaysOnTop = settings.alwaysOnTop
            showInMenuBar = settings.showInMenuBar
        }
    }

    private let settings: SettingsStore
    @ObservedObject private var updater: Updater
    private let close: () -> Void
    @StateObject private var draft: Draft

    init(settings: SettingsStore, updater: Updater, close: @escaping () -> Void) {
        self.settings = settings
        self.updater = updater
        self.close = close
        _draft = StateObject(wrappedValue: Draft(settings))
    }

    var body: some View {
        VStack(spacing: 0) {
            Text("Settings")
                .font(SpaceGrotesk.font(size: 18, weight: 600))
                .foregroundStyle(Palette.primary)
                .frame(height: 40)
            ScrollView {
                form
                    .padding(.horizontal, 24)
                    .padding(.vertical, 16)
                    .frame(maxWidth: 384)
                    .frame(maxWidth: .infinity)
            }
            .overlay(alignment: .top) {
                LinearGradient(colors: [Palette.headerShade, .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: 24)
                    .allowsHitTesting(false)
            }
        }
        .background {
            Button("Cancel", action: close)
                .keyboardShortcut(.cancelAction)
                .opacity(0)
                .accessibilityHidden(true)
        }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Target Time")
                .font(SpaceGrotesk.font(size: 14, weight: 400))
                .foregroundStyle(Palette.label)
                .frame(height: 24)
                .accessibilityHidden(true)  // The picker has the same label.
            targetPicker.padding(.top, 4)
            checkbox("Always on top", isOn: $draft.alwaysOnTop)
            checkbox("Show in menu bar", isOn: $draft.showInMenuBar)
            HoverButton(action: save) { hovering in
                Text("Done")
                    .font(SpaceGrotesk.font(size: 16, weight: 500))
                    .foregroundStyle(Palette.onButton)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .background(hovering ? Palette.buttonHover : Palette.primary, in: .rect(cornerRadius: 8))
            }
            .keyboardShortcut(.defaultAction)
            .padding(.top, 16)
            if updater.isEnabled { updateButton.padding(.top, 12) }
        }
    }

    private var targetPicker: some View {
        HStack {
            Text(draft.target.label)
                .font(SpaceGrotesk.font(size: 16, weight: 400))
            Spacer()
            Image(systemName: "chevron.down").font(.system(size: 10, weight: .medium))
        }
        .foregroundStyle(Palette.primary)
        .padding(.leading, 17)
        .padding(.trailing, 13)
        .frame(height: 40)
        .background(Palette.field, in: .rect(cornerRadius: 8))
        .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Palette.fieldBorder) }
        .accessibilityHidden(true)
        .overlay { TargetPopUpButton(target: $draft.target) }
    }

    private func checkbox(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Text(title)
                .font(SpaceGrotesk.font(size: 16, weight: 400))
                .foregroundStyle(Palette.label)
                .padding(.leading, 6)
        }
        .toggleStyle(.checkbox)
        .frame(height: 24)
        .padding(.top, 16)
    }

    private var updateButton: some View {
        let (title, color): (String, Color?) =
            switch updater.status {
            case .idle: ("Check for Updates", nil)
            case .checking: ("Checking...", nil)
            case .upToDate: ("You're up to date!", Palette.green)
            case .failed: ("Could not check for updates", Palette.red)
            }
        let disabled = updater.status == .checking || updater.status == .upToDate
        return HoverButton(action: { updater.check(showsResult: true) }) { hovering in
            Text(title)
                .font(SpaceGrotesk.font(size: 14, weight: 400))
                .foregroundStyle(color ?? (hovering && !disabled ? Palette.secondaryHover : Palette.secondary))
                .frame(maxWidth: .infinity)
                .frame(height: 36)
        }
        .disabled(disabled)
        .opacity(disabled ? 0.7 : 1)
    }

    private func save() {
        if settings.target != draft.target { settings.target = draft.target }
        if settings.alwaysOnTop != draft.alwaysOnTop { settings.alwaysOnTop = draft.alwaysOnTop }
        if settings.showInMenuBar != draft.showInMenuBar { settings.showInMenuBar = draft.showInMenuBar }
        close()
    }
}

/// An invisible native pop-up button, laid over the styled field for its menu.
private struct TargetPopUpButton: NSViewRepresentable {
    @Binding var target: TargetTime

    @MainActor
    final class Coordinator: NSObject {
        var select: (TargetTime) -> Void = { _ in }
        @objc func changed(_ sender: NSPopUpButton) { select(TargetTime.choices[sender.indexOfSelectedItem]) }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSPopUpButton {
        let button = NSPopUpButton()
        button.isTransparent = true
        button.addItems(withTitles: TargetTime.choices.map(\.label))
        button.target = context.coordinator
        button.action = #selector(Coordinator.changed)
        button.setAccessibilityLabel("Target Time")
        return button
    }

    func updateNSView(_ button: NSPopUpButton, context: Context) {
        context.coordinator.select = { target = $0 }
        button.selectItem(at: TargetTime.choices.firstIndex(of: target) ?? -1)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSPopUpButton, context: Context) -> CGSize? {
        proposal.replacingUnspecifiedDimensions()
    }
}
