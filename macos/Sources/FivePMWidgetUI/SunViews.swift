import FivePMCore
import SwiftUI

extension CountdownEntry {
    var dayProgress: Double? { target.dayProgress(from: dayStart, at: date) }
}

/// The time left over a sun that reaches the sea at the target.
struct SunsetView: View {
    let entry: CountdownEntry
    private let theme = Theme()

    var body: some View {
        GeometryReader { geometry in
            let wide = geometry.size.width > geometry.size.height * 1.5
            TimeLeft(entry: entry, size: wide ? 64 : 42, subtitleSize: wide ? 17 : 13, onScene: true)
                .padding(18)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        // The system removes the background in its other modes, so the scene moves in front of it.
        .background { if !theme.isFullColor { SunsetScene(entry: entry) } }
    }
}

/// The sun and the sea of the app icon. Before the day starts, the moon is up instead.
public struct SunsetScene: View {
    let entry: CountdownEntry
    private let theme = Theme()
    /// The whole screen of the iPhone app: the sun rises higher and stays smaller.
    private var isScreen = false
    /// Where the sun starts on a screen, as a part of its height: lower on a Watch, below the digits.
    #if os(watchOS)
    private static let screenTop = 0.5
    #else
    private static let screenTop = 0.42
    #endif
    private var colors: SunsetColors?

    init(entry: CountdownEntry) { self.entry = entry }

    /// The scene at `date`, filling the screen of the iPhone and iPad app, in its `colors`.
    public init(date: Date, target: TargetTime, dayStart: TargetTime, colors: SunsetColors) {
        entry = CountdownEntry(date: date, target: target, dayStart: dayStart)
        isScreen = true
        self.colors = colors
    }

    public var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let wide = size.width > size.height * 1.5
            let progress = entry.dayProgress
            let horizon = size.height * (isScreen ? 0.8 : 0.76)
            let radius = isScreen
                ? min(size.width * 0.16, size.height * 0.08) : size.height * (wide ? 0.16 : 0.125)
            let top = size.height * (isScreen ? Self.screenTop : wide ? 0.3 : 0.6)
            let y = top + (horizon + radius * 0.5 - top) * (progress ?? 0)
            let x = size.width * (isScreen ? (size.width > size.height ? 0.78 : 0.68) : wide ? 0.8 : 0.74)
            let colors = colors ?? (progress == nil ? .night : .day)
            let light = theme.isFullColor ? colors.sun : .primary

            ZStack(alignment: .topLeading) {
                if theme.isFullColor { colors.sky }
                ZStack {
                    Circle().fill(light).widgetAccentable()
                    if theme.isFullColor { SleepyFace().stroke(
                        colors.face,
                        style: StrokeStyle(lineWidth: radius * 0.1, lineCap: .round)) }
                }
                .frame(width: radius * 2, height: radius * 2)
                .position(x: x, y: y)
                .mask(alignment: .top) { Rectangle().frame(height: horizon) }
                Group {
                    if theme.isFullColor {
                        colors.sea
                    } else {
                        Color.primary.opacity(0.2).frame(height: 2)
                    }
                }
                .padding(.top, horizon)
                VStack(spacing: size.height * 0.04) {
                    Capsule().frame(width: radius * 1.6, height: 3)
                    Capsule().frame(width: radius, height: 3)
                }
                .foregroundStyle(light.opacity(theme.isFullColor ? 1 : 0.5))
                .position(x: x, y: (horizon + size.height) / 2)
            }
        }
    }
}

/// The colours of the Sunset scene.
public struct SunsetColors: Sendable {
    let sky, sea, sun, face: Color

    public init(sky: Color, sea: Color, sun: Color, face: Color) {
        (self.sky, self.sea, self.sun, self.face) = (sky, sea, sun, face)
    }

    static let day = SunsetColors(
        sky: Color(hex: 0xB5462A), sea: Color(hex: 0x4B2545), sun: Color(hex: 0xFFE3A3), face: Color(hex: 0x7A3B69))
    static let night = SunsetColors(
        sky: Color(hex: 0x262A55), sea: Color(hex: 0x15173A), sun: Color(hex: 0xDCDDF2), face: Color(hex: 0x262A55))
}

/// The icon's closed eyes and smile.
private struct SleepyFace: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            for (x, y) in [(0.23, 0.36), (0.6, 0.36), (0.415, 0.48)] {
                let start = CGPoint(x: rect.width * x, y: rect.height * y)
                path.move(to: start)
                path.addQuadCurve(
                    to: CGPoint(x: start.x + rect.width * 0.17, y: start.y),
                    control: CGPoint(x: start.x + rect.width * 0.085, y: start.y + rect.height * 0.085))
            }
        }
    }
}

/// The time left, with the sun on its way from the start of the day to the target.
struct SunPathView: View {
    let entry: CountdownEntry
    private let theme = Theme()

    var body: some View {
        #if os(watchOS)
        // The large place on a watch face.
        HStack(spacing: 8) {
            TimeLeft(entry: entry, size: 30, subtitleSize: 13).layoutPriority(1)
            SunArc(entry: entry, sun: 11).frame(minWidth: 56, maxHeight: 42)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        #else
        GeometryReader { geometry in
            if geometry.size.width > geometry.size.height * 1.5 {
                HStack(spacing: 16) {
                    TimeLeft(entry: entry, size: 52, subtitleSize: 16)
                    VStack(spacing: 6) {
                        SunArc(entry: entry, sun: 22)
                        HStack {
                            Text(entry.dayStart.label)
                            Spacer()
                            Text(entry.target.label)
                        }
                        .font(SpaceGrotesk.font(size: 12, weight: 400))
                        .foregroundStyle(theme.secondary)
                    }
                    .frame(height: 96)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    TimeLeft(entry: entry, size: 42, subtitleSize: 13)
                    Spacer(minLength: 8)
                    SunArc(entry: entry, sun: 18, flatness: 0.62).frame(height: 50)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
        }
        .padding(18)
        #endif
    }
}

/// The sun's arc over the horizon: half a circle, or lower with a `flatness` under 1.
private struct SunArc: View {
    let entry: CountdownEntry
    let sun: CGFloat
    var flatness: CGFloat = 1
    private let theme = Theme()

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let margin = sun / 2 + 1
            let radius = min(size.width / 2 - margin, (size.height - margin) / flatness)
            let place = CGAffineTransform(translationX: size.width / 2, y: size.height)
                .scaledBy(x: radius, y: radius * flatness)
            arc(to: 1, place).stroke(theme.faint, style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [0.1, 8]))
            Rectangle().fill(theme.faint).frame(height: 2).position(x: size.width / 2, y: size.height)
            if let progress = entry.dayProgress {
                arc(to: progress, place)
                    .stroke(theme.orange, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .widgetAccentable()
                Circle().fill(theme.orange).widgetAccentable().frame(width: sun, height: sun)
                    .position(CGPoint(x: -cos(progress * .pi), y: -sin(progress * .pi)).applying(place))
            }
        }
        .mask { Rectangle().padding(.top, -20).padding(.horizontal, -20) }  // Nothing below the horizon.
    }

    private func arc(to progress: Double, _ place: CGAffineTransform) -> Path {
        Path { path in
            path.addArc(
                center: .zero, radius: 1, startAngle: .degrees(180), endAngle: .degrees(180 + 180 * progress),
                clockwise: false, transform: place)
        }
    }
}

/// The sun of the app icon, with its rays, its face and its cheeks, to set behind a sea. The rays reach out of its
/// frame, which is the size of the sun.
public struct IconSun: View {
    let sun, face: Color

    public init(sun: Color, face: Color) { (self.sun, self.face) = (sun, face) }

    public var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            ZStack {
                // Up, up the sides, and almost level, as on the icon.
                ForEach([-78.0, -42, 0, 42, 78], id: \.self) { angle in
                    Capsule()
                        .fill(sun)
                        .frame(width: size * 0.075, height: size * 0.17)
                        .offset(y: -size * 0.7)
                        .rotationEffect(.degrees(angle))
                }
                Circle().fill(sun)
                ForEach([0.2, 0.8], id: \.self) { x in
                    Circle()
                        .fill(Color(hex: 0xF7A9A0).opacity(0.8))
                        .frame(width: size * 0.11, height: size * 0.11)
                        .position(x: size * x, y: size * 0.5)
                }
                SleepyFace().stroke(face, style: StrokeStyle(lineWidth: size * 0.045, lineCap: .round))
            }
            .frame(width: size, height: size)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
