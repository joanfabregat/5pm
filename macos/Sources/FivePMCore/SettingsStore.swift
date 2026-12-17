import Combine
import Foundation

/// How the app appears. Widgets work in both modes.
public enum AppMode: String, CaseIterable, Sendable {
    /// A window and a Dock icon, with the menu bar timer as an option.
    case window
    /// Only the menu bar timer.
    case menuBar
}

/// What the menu bar timer shows next to the time.
public enum MenuBarIcon: String, CaseIterable, Sendable {
    case sun, clock, hourglass, cup, door, none
}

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
    /// When the sun starts its way down in the widgets.
    @Published public var dayStart: TargetTime {
        didSet {
            defaults.set(dayStart.hour, forKey: "dayStartHour")
            defaults.set(dayStart.minute, forKey: "dayStartMinute")
        }
    }
    /// Whether time past the target counts as overtime until midnight.
    @Published public var countsOvertime: Bool {
        didSet { defaults.set(countsOvertime, forKey: "countsOvertime") }
    }
    @Published public var alwaysOnTop: Bool {
        didSet { defaults.set(alwaysOnTop, forKey: "alwaysOnTop") }
    }
    @Published public var mode: AppMode {
        didSet { defaults.set(mode.rawValue, forKey: "mode") }
    }
    /// Whether window mode also has the menu bar timer.
    @Published public var showInMenuBar: Bool {
        didSet { defaults.set(showInMenuBar, forKey: "showInMenuBar") }
    }
    @Published public var menuBarIcon: MenuBarIcon {
        didSet { defaults.set(menuBarIcon.rawValue, forKey: "menuBarIcon") }
    }
    /// Whether the menu bar timer turns orange in the last hour and red in overtime.
    @Published public var menuBarColors: Bool {
        didSet { defaults.set(menuBarColors, forKey: "menuBarColors") }
    }

    /// How much of the glass shows through the window, from 0 to 1.
    @Published public var transparency: Double {
        didSet { defaults.set(transparency, forKey: "transparency") }
    }

    public var showsMenuBarTimer: Bool { mode == .menuBar || showInMenuBar }

    public let defaults: UserDefaults
    private var localeChanges: AnyCancellable?

    public init(defaults: UserDefaults = SettingsStore.sharedDefaults) {
        self.defaults = defaults
        target = Self.target(in: defaults)
        dayStart = Self.dayStart(in: defaults)
        countsOvertime = Self.countsOvertime(in: defaults)
        alwaysOnTop = defaults.bool(forKey: "alwaysOnTop")
        mode = defaults.string(forKey: "mode").flatMap(AppMode.init) ?? .window
        showInMenuBar = defaults.bool(forKey: "showInMenuBar")
        menuBarIcon = defaults.string(forKey: "menuBarIcon").flatMap(MenuBarIcon.init) ?? .sun
        menuBarColors = defaults.bool(forKey: "menuBarColors")
        transparency = defaults.object(forKey: "transparency") == nil ? 0.4 : defaults.double(forKey: "transparency")
        // The target's label depends on the Mac's 24-hour time setting.
        localeChanges = NotificationCenter.default.publisher(for: NSLocale.currentLocaleDidChangeNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.objectWillChange.send() }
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

    nonisolated public static func countsOvertime(in defaults: UserDefaults = sharedDefaults) -> Bool {
        defaults.object(forKey: "countsOvertime") == nil || defaults.bool(forKey: "countsOvertime")
    }

    nonisolated public static func dayStart(in defaults: UserDefaults = sharedDefaults) -> TargetTime {
        TargetTime(
            hour: defaults.object(forKey: "dayStartHour") as? Int ?? 9,
            minute: defaults.object(forKey: "dayStartMinute") as? Int ?? 0
        )
    }
}
