import AppKit
import FivePMCore

extension NSButton {
    func show(_ countdown: Countdown, icon: MenuBarIcon, colored: Bool) {
        let color: NSColor? = !colored ? nil
            : countdown.isOvertime ? .systemRed
            : countdown.totalMinutes < 60 ? .systemOrange : nil
        // Without a color, the menu bar picks one that suits the wallpaper.
        image = color.flatMap { icon.image?.filled(with: $0) } ?? icon.image
        imagePosition = image == nil ? .noImage : .imageLeading
        if let color, let font {
            attributedTitle = NSAttributedString(
                string: countdown.label, attributes: [.font: font, .foregroundColor: color])
        } else {
            title = countdown.label
        }
    }
}

extension MenuBarIcon {
    var name: String {
        switch self {
        case .sun: "Setting Sun"
        case .clock: "Clock"
        case .hourglass: "Hourglass"
        case .cup: "Cup"
        case .door: "Open Door"
        case .none: "None"
        }
    }

    var image: NSImage? {
        switch self {
        case .sun: .settingSun
        case .clock: symbol("clock")
        case .hourglass: symbol("hourglass")
        case .cup: symbol("cup.and.saucer")
        case .door: symbol("door.left.hand.open")
        case .none: nil
        }
    }

    private func symbol(_ symbol: String) -> NSImage? {
        NSImage(systemSymbolName: symbol, accessibilityDescription: name)?
            .withSymbolConfiguration(.init(pointSize: 13, weight: .medium))
    }
}

private extension NSImage {
    /// The app icon's sun, reduced to lines. It is drawn above the middle, level with the menu bar's digits.
    static let settingSun: NSImage = {
        let svg = """
            <svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 18 18" fill="none" \
            stroke="#000" stroke-width="1.6" stroke-linecap="round">\
            <path transform="translate(1.08 0.24) scale(0.88)" d="M4.5 12a4.5 4.5 0 0 1 9 0M1.5 12h15M5.5 15h7M9 3.2v1.6M3.4 6.4l1.1 1.1M14.6 6.4l-1.1 1.1"/></svg>
            """
        let image = NSImage(data: Data(svg.utf8))!
        image.isTemplate = true
        return image
    }()

    /// The handler runs at each drawing, so the color follows light and dark mode.
    func filled(with color: NSColor) -> NSImage {
        NSImage(size: size, flipped: false) { rect in
            self.draw(in: rect)
            color.set()
            rect.fill(using: .sourceAtop)
            return true
        }
    }
}
