import AppKit
import SwiftUI

final class AboutWindow: NSWindow {
    init() {
        super.init(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        isRestorable = false
        title = "About 5pm"
        contentViewController = NSHostingController(rootView: AboutView())
    }

    /// Escape closes the window.
    override func cancelOperation(_ sender: Any?) { performClose(sender) }
}

struct AboutView: View {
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
            Text("A minimalist countdown to the end of your workday.").padding(.top, 8)
            Text("Made by Joan Fabrégat").padding(.top, 8)
            Link("5pm.joanfabregat.com", destination: URL(string: "https://5pm.joanfabregat.com")!)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 28)
        .padding(.top, 12)
        .padding(.bottom, 24)
        .frame(width: 300)
    }
}
