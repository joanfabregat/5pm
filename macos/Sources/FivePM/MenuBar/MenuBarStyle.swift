import AppKit
import FivePMCore
import SwiftUI

extension NSButton {
    /// `dayProgress` is nil outside the day, as in `TargetTime.dayProgress`.
    func show(
        _ countdown: Countdown, dayProgress: Double?, icon: MenuBarIcon, time: MenuBarTime, colored: Bool
    ) {
        let color: NSColor? = !colored ? nil
            : countdown.isOvertime ? .systemRed
            : countdown.totalMinutes < 60 ? .systemOrange : nil
        let icon = icon.image(dayProgress: countdown.isOvertime ? nil : dayProgress, isOver: countdown.isOvertime)
        // Something has to show, or the timer could not be clicked.
        let label = countdown.label(as: icon == nil && time == .hidden ? .digits : time)
        // Without a color, the menu bar picks one that suits the wallpaper.
        image = color.flatMap { icon?.filled(with: $0) } ?? icon
        imagePosition = image == nil ? .noImage : label.isEmpty ? .imageOnly : .imageLeading
        if let color, let font {
            attributedTitle = NSAttributedString(
                string: label, attributes: [.font: font, .foregroundColor: color])
        } else {
            title = label
        }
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
