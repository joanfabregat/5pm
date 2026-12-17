import AppKit
import FivePMCore

/// The settings file of the Tauri version (1.x). It is only ever read, and not by the App Store edition: 1.x
/// was never there, and the sandbox keeps the file out of reach.
struct LegacySettings: Decodable {
    /// In physical pixels, from the top left of the primary screen.
    struct WindowState: Decodable {
        let x, y, width, height: Double
    }
    struct Screen {
        let frame: NSRect
        let scale: CGFloat
    }

    let targetHour: Int?
    let targetMinute: Int?
    let alwaysOnTop: Bool?
    let windowState: WindowState?

    /// In the real home folder. In the sandbox, the usual functions return the app's own.
    static var file: URL? {
        guard let home = getpwuid(getuid())?.pointee.pw_dir else { return nil }
        return URL(filePath: String(cString: home))
            .appending(path: "Library/Application Support/com.5pm.desktop/settings.json")
    }

    static func importOnFirstLaunch() {
        let defaults = SettingsStore.sharedDefaults
        guard !defaults.bool(forKey: "importedLegacySettings") else { return }
        defaults.set(true, forKey: "importedLegacySettings")
        guard let file, let data = try? Data(contentsOf: file),
            let legacy = try? JSONDecoder().decode(LegacySettings.self, from: data)
        else { return }
        legacy.store(
            in: defaults,
            screens: NSScreen.screens.map { Screen(frame: $0.frame, scale: $0.backingScaleFactor) })
    }

    func store(in defaults: UserDefaults, screens: [Screen]) {
        if let targetHour, 0..<24 ~= targetHour { defaults.set(targetHour, forKey: "targetHour") }
        if let targetMinute, 0..<60 ~= targetMinute { defaults.set(targetMinute, forKey: "targetMinute") }
        if let alwaysOnTop { defaults.set(alwaysOnTop, forKey: "alwaysOnTop") }
        if let frame = windowFrame(on: screens) {
            defaults.set(NSStringFromRect(frame), forKey: MainWindow.frameKey)
        }
    }

    /// The window's frame in AppKit coordinates. Pixels were scaled by the window's own screen, which
    /// the file does not name, so this takes the first screen whose scale puts the window on it.
    func windowFrame(on screens: [Screen]) -> NSRect? {
        guard let windowState, let primary = screens.first else { return nil }
        func frame(scale: CGFloat) -> NSRect {
            let height = windowState.height / scale
            return NSRect(
                x: windowState.x / scale, y: primary.frame.maxY - windowState.y / scale - height,
                width: windowState.width / scale, height: height)
        }
        let screen = screens.first { $0.frame.showsEnough(of: frame(scale: $0.scale)) }
        return frame(scale: (screen ?? primary).scale)
    }
}
