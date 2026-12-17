import AppKit
import SwiftUI

/// The translucent window. It remembers its frame across launches.
final class MainWindow: NSWindow {
    static let minimumSize = NSSize(width: 280, height: 180)
    nonisolated static let frameKey = "windowFrame"
    private let defaults: UserDefaults

    /// Floats above other windows, with the clear variant of Liquid Glass.
    var staysOnTop = false {
        didSet {
            level = staysOnTop ? .floating : .normal
            if #available(macOS 26, *), let glass = contentView as? NSGlassEffectView {
                glass.style = staysOnTop ? .clear : .regular
            }
        }
    }

    init(defaults: UserDefaults, rootView: some View) {
        self.defaults = defaults
        super.init(
            contentRect: NSRect(origin: .zero, size: Self.minimumSize),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        title = "5pm"
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isReleasedWhenClosed = false
        isRestorable = false
        isOpaque = false
        backgroundColor = .clear
        contentMinSize = Self.minimumSize

        let hostingView = ContentView(rootView: rootView)
        hostingView.safeAreaRegions = []  // Draw under the title bar.
        hostingView.sizingOptions = []
        let background = Self.makeBackground()
        background.frame.size = Self.minimumSize
        hostingView.frame = background.bounds
        hostingView.autoresizingMask = [.width, .height]
        background.addSubview(hostingView)
        contentView = background
        restoreFrame()
    }

    /// Liquid Glass, or the popover material before macOS 26.
    private static func makeBackground() -> NSView {
        if #available(macOS 26, *) {
            let glass = NSGlassEffectView()
            glass.cornerRadius = 0  // The window clips its own corners.
            return glass
        }
        let material = NSVisualEffectView()
        material.material = .popover
        material.state = .active
        return material
    }

    func saveFrame() {
        guard !styleMask.contains(.fullScreen) else { return }
        defaults.set(NSStringFromRect(frame), forKey: Self.frameKey)
    }

    private func restoreFrame() {
        var saved = NSRectFromString(defaults.string(forKey: Self.frameKey) ?? "")
        saved.size.width = max(saved.width, Self.minimumSize.width)
        saved.size.height = max(saved.height, Self.minimumSize.height)
        setFrame(saved, display: false)
        if defaults.string(forKey: Self.frameKey) == nil
            || !NSScreen.screens.contains(where: { $0.frame.showsEnough(of: saved) }) {
            center()
        }
    }
}

extension NSRect {
    /// Whether at least 100x100 points of `window` are on this screen.
    func showsEnough(of window: NSRect) -> Bool {
        let overlap = intersection(window)
        return overlap.width >= 100 && overlap.height >= 100
    }
}

/// Lets the update banner's buttons work under the title bar, where AppKit would drag the window instead.
private final class ContentView<Content: View>: NSHostingView<Content> {
    override var mouseDownCanMoveWindow: Bool { false }
}

/// Moves the window when dragged, like a title bar.
struct WindowDragArea: NSViewRepresentable {
    private final class DragView: NSView {
        override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    }
    func makeNSView(context: Context) -> NSView { DragView() }
    func updateNSView(_ view: NSView, context: Context) {}
}
