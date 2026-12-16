import AppKit
import SwiftUI

/// The bundled Space Grotesk variable font (weights 300-700).
public enum SpaceGrotesk {
    /// Call once at launch, in the app and in the widget.
    public static func register() {
        guard let url = Bundle.main.url(forResource: "SpaceGrotesk", withExtension: "woff2") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }

    public static func nsFont(size: CGFloat, weight: CGFloat, tabularDigits: Bool = false) -> NSFont {
        var attributes: [CFString: Any] = [
            kCTFontNameAttribute: "SpaceGrotesk-Light",
            kCTFontVariationAttribute: [0x7767_6874: weight],  // 'wght'
        ]
        if tabularDigits {
            attributes[kCTFontFeatureSettingsAttribute] = [
                [kCTFontOpenTypeFeatureTag: "tnum", kCTFontOpenTypeFeatureValue: 1] as [CFString: Any]
            ]
        }
        return CTFontCreateWithFontDescriptor(
            CTFontDescriptorCreateWithAttributes(attributes as CFDictionary), size, nil) as NSFont
    }

    public static func font(size: CGFloat, weight: CGFloat, tabularDigits: Bool = false) -> Font {
        Font(nsFont(size: size, weight: weight, tabularDigits: tabularDigits))
    }
}
