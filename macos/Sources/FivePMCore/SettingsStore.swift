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
    case sun
    /// A sun that goes down during the day, and a moon outside it.
    case day
    /// A pie that empties during the day.
    case pie
    case clock, hourglass, cup, door, none
}

/// How the menu bar timer writes the time.
public enum MenuBarTime: String, CaseIterable, Sendable {
    /// "07:19"
    case digits
    /// "7h 19m"
    case units
    /// "7h", and minutes in the last hour.
    case short
    case hidden
}

/// Settings shared by the app and its widget through the app group.
@MainActor
public final class SettingsStore: ObservableObject {
    /// iOS and watchOS want the "group." prefix, and the Mac app predates it. Devices share settings through
    /// iCloud, not through this group, so the two names never need to meet.
    #if !os(macOS)
    nonisolated public static let appGroup = "group.com.joanfabregat.5pm"
    #else
    nonisolated public static let appGroup = "9Z34JKBNG5.com.joanfabregat.5pm"
    #endif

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
    @Published public var menuBarTime: MenuBarTime {
        didSet { defaults.set(menuBarTime.rawValue, forKey: "menuBarTime") }
    }
    /// Whether the menu bar timer turns orange in the last hour and red in overtime.
    @Published public var menuBarColors: Bool {
        didSet { defaults.set(menuBarColors, forKey: "menuBarColors") }
    }

    /// How much of the glass shows through the window, from 0 to 1.
    @Published public var transparency: Double {
        didSet { defaults.set(transparency, forKey: "transparency") }
    }

    /// The days with a target, as weekdays from 1, Sunday, to 7, Saturday.
    /// Other days go without notifications and with a dimmed menu bar timer.
    @Published public var workingDays: Set<Int> {
        didSet { defaults.set(workingDays.sorted(), forKey: "workingDays") }
    }
    @Published public var notifiesAtTarget: Bool {
        didSet { defaults.set(notifiesAtTarget, forKey: "notifiesAtTarget") }
    }
    /// How long before the target to send a warning, or 0 for none.
    @Published public var warningMinutes: Int {
        didSet { defaults.set(warningMinutes, forKey: "warningMinutes") }
    }

    /// Whether the synced settings follow the user's iCloud account.
    @Published public var syncsWithICloud: Bool {
        didSet { defaults.set(syncsWithICloud, forKey: "syncsWithICloud") }
    }
    /// When the synced settings last changed, here or on another Mac.
    public private(set) var syncedChangedAt: Date {
        get { defaults.object(forKey: "syncedChangedAt") as? Date ?? .distantPast }
        set { defaults.set(newValue, forKey: "syncedChangedAt") }
    }
    /// Fires when iCloud needs the synced settings: after the user changes one here, or on a paired Watch or iPhone.
    public let syncedChanges = PassthroughSubject<Void, Never>()
    private var lastSynced: SyncedSettings?
    private var syncedWatch: AnyCancellable?

    public var reminders: [Reminder] {
        var minutes = notifiesAtTarget ? [0] : []
        if warningMinutes > 0 { minutes.append(warningMinutes) }
        return minutes.flatMap { Reminder.all(for: target, minutesBefore: $0, workingDays: workingDays) }
    }

    public var synced: SyncedSettings {
        SyncedSettings(
            targetHour: target.hour, targetMinute: target.minute, dayStartHour: dayStart.hour,
            dayStartMinute: dayStart.minute, countsOvertime: countsOvertime, workingDays: workingDays.sorted(),
            notifiesAtTarget: notifiesAtTarget, warningMinutes: warningMinutes, menuBarIcon: menuBarIcon.rawValue,
            menuBarTime: menuBarTime.rawValue, menuBarColors: menuBarColors)
    }

    /// Takes the settings of another Mac. Unknown values, from a newer version of 5pm, leave the setting as it is.
    public func apply(_ settings: SyncedSettings, changedAt: Date) {
        let target = TargetTime(hour: settings.targetHour, minute: settings.targetMinute)
        if TargetTime.choices.contains(target) { self.target = target }
        let dayStart = TargetTime(hour: settings.dayStartHour, minute: settings.dayStartMinute)
        if TargetTime.choices.contains(dayStart) { self.dayStart = dayStart }
        countsOvertime = settings.countsOvertime
        if settings.workingDays.allSatisfy({ 1...7 ~= $0 }) { workingDays = Set(settings.workingDays) }
        notifiesAtTarget = settings.notifiesAtTarget
        if settings.warningMinutes >= 0, settings.warningMinutes <= 24 * 60 { warningMinutes = settings.warningMinutes }
        menuBarIcon = MenuBarIcon(rawValue: settings.menuBarIcon) ?? menuBarIcon
        menuBarTime = MenuBarTime(rawValue: settings.menuBarTime) ?? menuBarTime
        // The icon and the time can't both be hidden.
        if menuBarIcon == .none, menuBarTime == .hidden { menuBarTime = .digits }
        menuBarColors = settings.menuBarColors
        lastSynced = synced
        syncedChangedAt = changedAt
    }

    /// Sets a starting value for a new user. It doesn't count as a change, so it never replaces what the user chose on
    /// another device.
    public func suggest(_ change: (SettingsStore) -> Void) {
        change(self)
        lastSynced = synced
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
        menuBarTime = defaults.string(forKey: "menuBarTime").flatMap(MenuBarTime.init) ?? .digits
        menuBarColors = defaults.bool(forKey: "menuBarColors")
        workingDays = Self.workingDays(in: defaults)
        notifiesAtTarget = defaults.bool(forKey: "notifiesAtTarget")
        warningMinutes = defaults.integer(forKey: "warningMinutes")
        transparency = defaults.object(forKey: "transparency") == nil ? 0.4 : defaults.double(forKey: "transparency")
        syncsWithICloud = defaults.bool(forKey: "syncsWithICloud")
        lastSynced = synced
        // objectWillChange fires before the values change, so look once they have.
        syncedWatch = objectWillChange.receive(on: DispatchQueue.main).sink { [weak self] in
            guard let self, synced != lastSynced else { return }
            lastSynced = synced
            syncedChangedAt = .now
            syncedChanges.send()
        }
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

    /// Every day, or the days outside the weekend for those who had "Working days only" on in beta 8 or before.
    nonisolated public static func workingDays(
        in defaults: UserDefaults = sharedDefaults, calendar: Calendar = .current
    ) -> Set<Int> {
        if let days = defaults.array(forKey: "workingDays") as? [Int] { return Set(days.filter { 1...7 ~= $0 }) }
        return defaults.bool(forKey: "workingDaysOnly") ? weekdays(calendar: calendar) : Set(1...7)
    }

    /// The days outside the weekend in the Mac's region.
    nonisolated public static func weekdays(calendar: Calendar = .current) -> Set<Int> {
        Set((0..<7).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: .now).flatMap {
                calendar.isDateInWeekend($0) ? nil : calendar.component(.weekday, from: $0)
            }
        })
    }

    /// Whether `date` falls on one of the working days.
    public func isWorkingDay(_ date: Date, calendar: Calendar = .current) -> Bool {
        workingDays.contains(calendar.component(.weekday, from: date))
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
