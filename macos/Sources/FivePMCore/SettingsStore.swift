import Foundation

/// Settings shared by the app and its widget through the app group.
@MainActor
public final class SettingsStore: ObservableObject {
    nonisolated public static let appGroup = "9Z34JKBNG5.com.5pm.desktop"

    @Published public var target: TargetTime {
        didSet {
            defaults.set(target.hour, forKey: "targetHour")
            defaults.set(target.minute, forKey: "targetMinute")
        }
    }
    @Published public var alwaysOnTop: Bool {
        didSet { defaults.set(alwaysOnTop, forKey: "alwaysOnTop") }
    }
    @Published public var showInMenuBar: Bool {
        didSet { defaults.set(showInMenuBar, forKey: "showInMenuBar") }
    }

    public let defaults: UserDefaults

    public init(defaults: UserDefaults = SettingsStore.sharedDefaults) {
        self.defaults = defaults
        target = Self.target(in: defaults)
        alwaysOnTop = defaults.bool(forKey: "alwaysOnTop")
        showInMenuBar = defaults.bool(forKey: "showInMenuBar")
    }

    nonisolated public static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: appGroup) ?? .standard
    }

    /// Reads the target without a store, for the widget's timeline provider.
    nonisolated public static func target(in defaults: UserDefaults = sharedDefaults) -> TargetTime {
        TargetTime(
            hour: defaults.object(forKey: "targetHour") as? Int ?? 17,
            minute: defaults.object(forKey: "targetMinute") as? Int ?? 0
        )
    }
}
