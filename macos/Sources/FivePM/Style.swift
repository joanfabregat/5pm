import AppKit
import SwiftUI

/// The Tailwind colours of the original design, as light/dark pairs.
enum Palette {
    static let primary = color(0x18181B, 0xF4F4F5)
    static let onButton = color(0xFFFFFF, 0x18181B)
    static let buttonHover = color(0x27272A, 0xE4E4E7)
    static let secondary = color(0x71717B, 0x9F9FA9)
    static let secondaryHover = color(0x3F3F46, 0xE4E4E7)
    static let hoverFill = color(0xF4F4F5, 0x27272A)
    static let label = color(0x52525C, 0x9F9FA9)
    static let field = color(0xFFFFFF, 0x27272A)
    static let fieldBorder = color(0xD4D4D8, 0x52525C)
    static let headerShade = color(0x000000, 0xFFFFFF).opacity(0.03)
    static let blue = color(0x2B7FFF, 0x2B7FFF)
    static let green = color(0x00A63E, 0x05DF72)
    static let red = color(0xFB2C36, 0xFF6467)

    /// Between the glass and the text, so that it stays legible over any background.
    static let glassScrim = color(0xE4E4E7, 0x18181B).opacity(0.6)

    private static func color(_ light: Int, _ dark: Int) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let hex = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
            return NSColor(
                srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        })
    }
}

/// A button without any system styling, whose label reacts to the pointer.
struct HoverButton<Label: View>: View {
    private final class Hover: ObservableObject {
        @Published var active = false
    }
    private struct PlainStyle: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            configuration.label.contentShape(.rect)
        }
    }

    let action: () -> Void
    @ViewBuilder let label: (_ hovering: Bool) -> Label
    @StateObject private var hover = Hover()

    var body: some View {
        Button(action: action) { label(hover.active) }
            .buttonStyle(PlainStyle())
            .onHover { hover.active = $0 }
            .animation(.easeInOut(duration: 0.15), value: hover.active)
    }
}

extension NSImage {
    /// The Lucide "settings" icon of the original.
    @MainActor static let gear: NSImage = {
        let svg = """
            <svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 24 24" fill="none" \
            stroke="#000" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">\
            <path d="M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08\
            a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51\
            a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08\
            a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18\
            a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39\
            a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-.09\
            a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25\
            a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z"/>\
            <circle cx="12" cy="12" r="3"/></svg>
            """
        let image = NSImage(data: Data(svg.utf8))!
        image.isTemplate = true
        return image
    }()
}
