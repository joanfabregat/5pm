import AppKit
import SwiftUI

final class AboutWindow: NSWindow {
    init(updater: Updater) {
        super.init(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        isRestorable = false
        title = "About 5pm"
        contentViewController = NSHostingController(rootView: AboutView(updater: updater))
    }

    /// Escape closes the window.
    override func cancelOperation(_ sender: Any?) { performClose(sender) }
}

struct AboutView: View {
    @ObservedObject var updater: Updater

    var body: some View {
        VStack(spacing: 6) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 112, height: 112)
                .accessibilityHidden(true)
            Text("5pm").font(.title.bold())
            Text("Version \(Bundle.main.shortVersion)")
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
            if updater.isEnabled { updateButton.padding(.top, 6) }
            Text("A minimalist countdown to the end of your workday.").padding(.top, 8)
            Text("Made by Joan Fabrégat").padding(.top, 8)
            Link("5pm.joanfabregat.com", destination: URL(string: "https://5pm.joanfabregat.com")!)
            Button("Acknowledgements", action: AcknowledgementsWindow.show).padding(.top, 10)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 28)
        .padding(.top, 12)
        .padding(.bottom, 24)
        .frame(width: 300)
    }

    /// Also says how the check went, so that the panel keeps its size.
    @ViewBuilder private var updateButton: some View {
        if let version = updater.availableVersion {
            Button("Update to \(version)…", action: updater.installUpdate).buttonStyle(.borderedProminent)
        } else {
            Button(updater.statusText ?? "Check for Updates") { updater.check(showsResult: true) }
                .disabled(updater.status != .idle)
        }
    }
}

/// The licences of the open-source software in the app.
final class AcknowledgementsWindow: NSWindow {
    private static var shown: AcknowledgementsWindow?

    static func show() {
        let window = shown ?? AcknowledgementsWindow()
        shown = window
        if !window.isVisible { window.center() }
        window.level = NSApp.keyWindow?.level ?? .normal
        window.makeKeyAndOrderFront(nil)
    }

    private init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 620, height: 520),
            styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        isRestorable = false
        title = "Acknowledgements"
        let url = Bundle.main.url(forResource: "Acknowledgements", withExtension: "txt")
        let text = url.flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? "The list is missing."
        let scroll = NSTextView.scrollableTextView()
        let view = scroll.documentView as! NSTextView
        view.isEditable = false
        view.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        view.textContainerInset = NSSize(width: 12, height: 12)
        view.string = text
        contentView = scroll
    }

    /// Escape closes the window.
    override func cancelOperation(_ sender: Any?) { performClose(sender) }
}
