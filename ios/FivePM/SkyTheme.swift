import FivePMCore
import FivePMKit
import FivePMWidgetUI
import SwiftUI

/// The colours of the app by day. Each device keeps its own choice. The night looks the same in all of them, and
/// the widgets keep the colours they have on the Mac.
enum SkyTheme: String, CaseIterable {
    case goldenHour, peach, pinkDusk, clearSky
    /// The Sunset widget's colours.
    case ember

    static let key = "skyTheme"
    /// What a new user starts with. Those who had the app before there was a choice keep `ember`.
    static let forNewUsers = goldenHour

    var name: LocalizedStringKey {
        switch self {
        case .goldenHour: "Golden hour"
        case .peach: "Peach"
        case .pinkDusk: "Pink dusk"
        case .clearSky: "Clear sky"
        case .ember: "Ember"
        }
    }

    var palette: SkyPalette {
        switch self {
        case .goldenHour:
            SkyPalette(
                top: 0xF2A455, bottom: 0xF7BB78, sea: 0x4B2545, sun: 0xFFF0C4, face: 0x7A3B69, path: 0xFFF6DC,
                ink: 0x3F1D3A, card: 0xFACB97, accent: 0x4B2545, glow: 0xFFE3A3, onGlow: 0x4B2545)
        case .peach:
            SkyPalette(
                top: 0xFFD6B8, bottom: 0xFFE4D0, sea: 0xB4482A, sun: 0xF6A445, face: 0x7A3B69, path: 0xE27A2C,
                ink: 0x4B2545, card: 0xFFF3EA, accent: 0xB4482A, glow: 0xFFF1E3, onGlow: 0x4B2545)
        case .pinkDusk:
            SkyPalette(
                top: 0xF2B4BA, bottom: 0xF8CDCE, sea: 0x7A3B69, sun: 0xFFE9B5, face: 0x7A3B69, path: 0xB8476F,
                ink: 0x4B2545, card: 0xFBDEDF, accent: 0x7A3B69, glow: 0xFFE3A3, onGlow: 0x4B2545)
        case .clearSky:
            SkyPalette(
                top: 0xAFD8EA, bottom: 0xCDE8F3, sea: 0x28627F, sun: 0xFFD166, face: 0x28627F, path: 0xE08A00,
                ink: 0x17324D, card: 0xE1F2F8, accent: 0x28627F, glow: 0xFFD166, onGlow: 0x17324D)
        case .ember:
            SkyPalette(
                top: 0xA63E25, bottom: 0xC9552F, sea: 0x4B2545, sun: 0xFFE3A3, face: 0x7A3B69, path: 0xFFE3A3,
                ink: 0xFFFFFF, card: 0x983A21, accent: 0x4B2545, glow: 0xFFE3A3, onGlow: 0x4B2545,
                flat: 0xB5462A, isDark: true)
        }
    }

    /// The colours at `date`: the theme's during the day, the night's before and after it.
    @MainActor
    func palette(at date: Date, settings: SettingsStore) -> SkyPalette {
        settings.target.dayProgress(from: settings.dayStart, at: date) == nil ? .night : palette
    }
}

/// The colours of one sky and its sea.
struct SkyPalette {
    /// The sky, a little lighter near the horizon, where the sun sets.
    let top, bottom: Color
    /// The Sunset design's sky, which is one colour.
    let flat: Color
    let sea: Color
    /// The sun of the Sunset design, and its face.
    let sun, face: Color
    /// The sun of the Arc design and the part of the arc behind it, which are thinner and need more contrast.
    let path: Color
    /// The text in the sky.
    let ink: Color
    /// The welcome's boxes, and what is selected in them.
    let card, accent: Color
    /// What stands out in the sea, and the text on it.
    let glow, onGlow: Color
    /// Whether the status bar is light.
    let isDark: Bool

    init(
        top: Int, bottom: Int, sea: Int, sun: Int, face: Int, path: Int, ink: Int, card: Int, accent: Int, glow: Int,
        onGlow: Int, flat: Int? = nil, isDark: Bool = false
    ) {
        (self.top, self.bottom, self.sea) = (Color(hex: top), Color(hex: bottom), Color(hex: sea))
        self.flat = Color(hex: flat ?? top)
        (self.sun, self.face, self.path) = (Color(hex: sun), Color(hex: face), Color(hex: path))
        (self.ink, self.card, self.accent) = (Color(hex: ink), Color(hex: card), Color(hex: accent))
        (self.glow, self.onGlow, self.isDark) = (Color(hex: glow), Color(hex: onGlow), isDark)
    }

    /// When the day is over or yet to come.
    static let night = SkyPalette(
        top: 0x1E2148, bottom: 0x2E3366, sea: 0x15173A, sun: 0xDCDDF2, face: 0x262A55, path: 0xDCDDF2,
        ink: 0xFFFFFF, card: 0x2E3366, accent: 0x15173A, glow: 0xDCDDF2, onGlow: 0x15173A,
        flat: 0x262A55, isDark: true)

    var sky: LinearGradient { LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom) }
    var colorScheme: ColorScheme { isDark ? .dark : .light }

    private static let foam = Color(hex: 0xFFF1E3)

    /// For the arc, whose labels are in the sea.
    func arc(isDayOff: Bool) -> SkyColors {
        SkyColors(
            sun: isDayOff ? ink.opacity(0.5) : path, line: ink.opacity(0.35), label: Self.foam.opacity(0.8),
            text: .white, dayFill: .white.opacity(0.12), onSun: onGlow)
    }

    /// For the week, in the sea.
    var week: SkyColors {
        SkyColors(
            sun: glow, line: .white.opacity(0.35), label: Self.foam.opacity(0.8), text: .white,
            dayFill: .white.opacity(0.12), onSun: onGlow)
    }

    var scene: SunsetColors { SunsetColors(sky: flat, sea: sea, sun: sun, face: face) }
}

extension Color {
    init(hex: Int) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

/// The themes as little skies in a row, under the name of the chosen one.
struct ThemePicker: View {
    @Binding var selection: SkyTheme
    var size: CGFloat = 40

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Colors")
                Spacer()
                Text(selection.name).opacity(0.7)
            }
            .accessibilityHidden(true)
            HStack(spacing: 0) {
                ForEach(SkyTheme.allCases, id: \.self) { theme in
                    swatch(theme).frame(maxWidth: .infinity)
                }
            }
        }
    }

    private func swatch(_ theme: SkyTheme) -> some View {
        let palette = theme.palette
        let isSelected = theme == selection
        return Button { selection = theme } label: {
            ZStack {
                palette.top
                Circle().fill(palette.sun).frame(width: size * 0.45, height: size * 0.45).offset(y: size * 0.08)
                palette.sea.frame(height: size * 0.4).frame(maxHeight: .infinity, alignment: .bottom)
            }
            .frame(width: size, height: size)
            .clipShape(.circle)
            .overlay { Circle().strokeBorder(.primary.opacity(0.15)) }
            .padding(4)
            .overlay { if isSelected { Circle().strokeBorder(Color.accentColor, lineWidth: 2.5) } }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(theme.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
