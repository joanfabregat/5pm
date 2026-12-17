import Foundation
import Testing
@testable import FivePM

private let retina = LegacySettings.Screen(frame: NSRect(x: 0, y: 0, width: 1512, height: 982), scale: 2)
private let external = LegacySettings.Screen(frame: NSRect(x: 1512, y: -98, width: 1920, height: 1080), scale: 1)

private func decode(_ json: String) throws -> LegacySettings {
    try JSONDecoder().decode(LegacySettings.self, from: Data(json.utf8))
}
private func withDefaults(test: String = #function, _ body: (UserDefaults) throws -> Void) rethrows {
    let name = "FivePMTests.\(test.prefix { $0 != "(" })"
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    try body(defaults)
}

@Test func importsEverySetting() throws {
    let legacy = try decode("""
        {"targetHour": 18, "targetMinute": 30, "alwaysOnTop": true,
         "windowState": {"x": 200, "y": 100, "width": 560, "height": 360}}
        """)
    withDefaults { defaults in
        legacy.store(in: defaults, screens: [retina])
        #expect(defaults.integer(forKey: "targetHour") == 18)
        #expect(defaults.integer(forKey: "targetMinute") == 30)
        #expect(defaults.bool(forKey: "alwaysOnTop"))
        // 100 pt from the left and 50 pt from the top.
        #expect(NSRectFromString(defaults.string(forKey: "windowFrame")!)
            == NSRect(x: 100, y: 982 - 50 - 180, width: 280, height: 180))
    }
}

@Test func ignoresMissingAndInvalidValues() throws {
    let legacy = try decode(#"{"targetHour": 24}"#)
    withDefaults { defaults in
        legacy.store(in: defaults, screens: [retina])
        for key in ["targetHour", "targetMinute", "alwaysOnTop", "windowFrame"] {
            #expect(defaults.object(forKey: key) == nil)
        }
    }
}

@Test func usesTheScaleOfTheWindowsScreen() throws {
    let legacy = try decode(#"{"windowState": {"x": 3000, "y": 800, "width": 280, "height": 180}}"#)
    #expect(legacy.windowFrame(on: [retina, external])
        == NSRect(x: 3000, y: 982 - 800 - 180, width: 280, height: 180))
}

@Test func needsAVisiblePartOfTheWindow() {
    #expect(retina.frame.showsEnough(of: NSRect(x: -180, y: 0, width: 280, height: 180)))
    #expect(!retina.frame.showsEnough(of: NSRect(x: -181, y: 0, width: 280, height: 180)))
    #expect(!retina.frame.showsEnough(of: NSRect(x: 5000, y: 0, width: 280, height: 180)))
}
