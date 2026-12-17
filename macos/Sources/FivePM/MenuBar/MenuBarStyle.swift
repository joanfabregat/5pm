import AppKit
import FivePMCore
import SwiftUI

extension NSButton {
    /// `dayProgress` is nil outside the day, as in `TargetTime.dayProgress`.
    func show(
        _ countdown: Countdown, dayProgress: Double?, icon: MenuBarIcon, time: MenuBarTime, colored: Bool,
        hasUpdate: Bool
    ) {
        let color: NSColor? = !colored ? nil
            : countdown.isOvertime ? .systemRed
            : countdown.totalMinutes < 60 ? .systemOrange : nil
        var icon = icon.image(dayProgress: countdown.isOvertime ? nil : dayProgress, isOver: countdown.isOvertime)
        // Something has to show, or the timer could not be clicked.
        let label = countdown.label(as: icon == nil && time == .hidden ? .digits : time)
        if hasUpdate { icon = icon?.withRoomForDot() }
        // Without a color, the menu bar picks one that suits the wallpaper.
        image = color.flatMap { icon?.filled(with: $0) } ?? icon ?? (hasUpdate ? .updateDot : nil)
        showsUpdateDot = hasUpdate && icon != nil
        imagePosition = image == nil ? .noImage : label.isEmpty ? .imageOnly : .imageLeading
        if let color, let font {
            attributedTitle = NSAttributedString(
                string: label, attributes: [.font: font, .foregroundColor: color])
        } else {
            title = label
        }
    }
}

private extension NSButton {
    var showsUpdateDot: Bool {
        get { subviews.contains { $0 is UpdateDot } }
        set {
            guard newValue != showsUpdateDot else { return }
            if newValue {
                let dot = UpdateDot(frame: bounds)
                dot.autoresizingMask = [.width, .height]
                addSubview(dot)
            } else {
                subviews.filter { $0 is UpdateDot }.forEach { $0.removeFromSuperview() }
            }
        }
    }
}

/// A blue dot on the corner of the button's icon. It is a view of its own because the menu bar draws icons in a
/// single color.
private final class UpdateDot: NSView {
    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func draw(_ dirtyRect: NSRect) {
        guard let button = superview as? NSButton, let cell = button.cell as? NSButtonCell else { return }
        let icon = cell.imageRect(forBounds: button.bounds)
        NSColor(Palette.blue).setFill()
        NSBezierPath(
            ovalIn: NSRect(x: icon.maxX - NSImage.dotInset.x, y: icon.minY + NSImage.dotInset.y, width: 0, height: 0)
                .insetBy(dx: -3, dy: -3)
        ).fill()
    }
}

extension MenuBarTime {
    /// An example of each format.
    var name: String {
        switch self {
        case .digits: "07:19"
        case .units: "7h 19m"
        case .short: "7h or 42m"
        case .hidden: "Hidden"
        }
    }
}

extension MenuBarIcon {
    var name: String {
        switch self {
        case .sun: "Setting Sun"
        case .day: "Follow the Day"
        case .pie: "Time Left"
        case .clock: "Clock"
        case .hourglass: "Hourglass"
        case .cup: "Cup"
        case .door: "Open Door"
        case .none: "None"
        }
    }

    /// The default values give the example shown in Settings.
    func image(dayProgress: Double? = 0.4, isOver: Bool = false) -> NSImage? {
        switch self {
        case .sun: .settingSun
        case .day: .day(progress: dayProgress)
        case .pie: .pie(left: isOver ? 0 : 1 - (dayProgress ?? 0))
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

    /// The sun on its way down to the horizon, or the moon without `progress`.
    static func day(progress: Double?) -> NSImage {
        template { context in
            let horizon = 3.6
            let center = CGPoint(x: 9, y: progress.map { 11.4 - 6.4 * $0 } ?? 11)
            func disc(_ center: CGPoint, _ radius: CGFloat) {
                context.fillEllipse(in: CGRect(origin: center, size: .zero).insetBy(dx: -radius, dy: -radius))
            }
            context.saveGState()
            context.clip(to: CGRect(x: 0, y: horizon + 1.6, width: 18, height: 18))
            if progress == nil {
                disc(center, 4.6)
                context.setBlendMode(.clear)  // Cut the crescent out of the disc.
                disc(CGPoint(x: center.x + 2.4, y: center.y + 1.6), 3.9)
            } else {
                disc(center, 2.9)
                for angle in stride(from: 0, to: 2 * Double.pi, by: .pi / 4) {
                    context.move(to: CGPoint(x: center.x + 4.7 * cos(angle), y: center.y + 4.7 * sin(angle)))
                    context.addLine(to: CGPoint(x: center.x + 5.6 * cos(angle), y: center.y + 5.6 * sin(angle)))
                }
                context.strokePath()
            }
            context.restoreGState()
            context.strokeLineSegments(between: [CGPoint(x: 2, y: horizon), CGPoint(x: 16, y: horizon)])
        }
    }

    static func pie(left: Double) -> NSImage {
        template { context in
            let center = CGPoint(x: 9, y: 9.7)
            context.strokeEllipse(in: CGRect(origin: center, size: .zero).insetBy(dx: -6.2, dy: -6.2))
            guard left > 0 else { return }
            context.move(to: center)
            // Like a clock: from the top, the gap grows clockwise.
            context.addArc(
                center: center, radius: 4.2, startAngle: .pi / 2, endAngle: .pi / 2 + 2 * .pi * left,
                clockwise: false)
            context.fillPath()
        }
    }

    private static func template(_ draw: @escaping (CGContext) -> Void) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            // A layer, so that clearing only affects this drawing.
            context.beginTransparencyLayer(auxiliaryInfo: nil)
            context.setLineWidth(1.4)
            context.setLineCap(.round)
            draw(context)
            context.endTransparencyLayer()
            return true
        }
        image.isTemplate = true
        return image
    }

    /// The middle of the dot, from the top right corner.
    static let dotInset = CGPoint(x: 2.8, y: 3.6)

    /// For timers without an icon.
    static let updateDot = NSImage(size: NSSize(width: 8, height: 8), flipped: false) { rect in
        NSColor(Palette.blue).setFill()
        NSBezierPath(ovalIn: rect.insetBy(dx: 1, dy: 1)).fill()
        return true
    }

    /// Clears a little more than the dot covers. Narrow icons also get some space on their right for it.
    func withRoomForDot() -> NSImage {
        let image = NSImage(size: NSSize(width: max(size.width, 17), height: size.height), flipped: false) { rect in
            self.draw(in: NSRect(origin: .zero, size: self.size))
            NSGraphicsContext.current?.compositingOperation = .clear
            NSBezierPath(
                ovalIn: NSRect(x: rect.maxX - Self.dotInset.x, y: rect.maxY - Self.dotInset.y, width: 0, height: 0)
                    .insetBy(dx: -4.4, dy: -4.4)
            ).fill()
            return true
        }
        image.isTemplate = isTemplate
        return image
    }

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
