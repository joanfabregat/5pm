import Foundation

/// The settings that follow the user from Mac to Mac. The window and the mode stay on each Mac.
public struct SyncedSettings: Codable, Equatable, Sendable {
    public var targetHour, targetMinute: Int
    public var dayStartHour, dayStartMinute: Int
    public var countsOvertime: Bool
    /// Weekdays from 1, Sunday, to 7, Saturday.
    public var workingDays: [Int]
    /// Each device keeps its own notifications, so that they don't go off on every device at once. They still travel
    /// because older versions of 5pm can't read the settings without them, but they never count as a change and are
    /// never applied.
    public var notifiesAtTarget: Bool
    public var warningMinutes: Int
    public var menuBarIcon: String
    public var menuBarTime: String
    public var menuBarColors: Bool

    public init(
        targetHour: Int, targetMinute: Int, dayStartHour: Int, dayStartMinute: Int, countsOvertime: Bool,
        workingDays: [Int], notifiesAtTarget: Bool, warningMinutes: Int, menuBarIcon: String, menuBarTime: String,
        menuBarColors: Bool
    ) {
        (self.targetHour, self.targetMinute, self.dayStartHour, self.dayStartMinute) =
            (targetHour, targetMinute, dayStartHour, dayStartMinute)
        (self.countsOvertime, self.workingDays, self.notifiesAtTarget, self.warningMinutes) =
            (countsOvertime, workingDays, notifiesAtTarget, warningMinutes)
        (self.menuBarIcon, self.menuBarTime, self.menuBarColors) = (menuBarIcon, menuBarTime, menuBarColors)
    }

    private enum CodingKeys: String, CodingKey {
        case targetHour, targetMinute, dayStartHour, dayStartMinute, countsOvertime, workingDays, notifiesAtTarget
        case warningMinutes, menuBarIcon, menuBarTime, menuBarColors
        /// Beta 8 and before had a switch instead of days.
        case workingDaysOnly
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let days = try c.decodeIfPresent([Int].self, forKey: .workingDays)
            ?? (try c.decodeIfPresent(Bool.self, forKey: .workingDaysOnly) == true
                ? SettingsStore.weekdays().sorted() : Array(1...7))
        self.init(
            targetHour: try c.decode(Int.self, forKey: .targetHour),
            targetMinute: try c.decode(Int.self, forKey: .targetMinute),
            dayStartHour: try c.decode(Int.self, forKey: .dayStartHour),
            dayStartMinute: try c.decode(Int.self, forKey: .dayStartMinute),
            countsOvertime: try c.decode(Bool.self, forKey: .countsOvertime), workingDays: days,
            notifiesAtTarget: try c.decode(Bool.self, forKey: .notifiesAtTarget),
            warningMinutes: try c.decode(Int.self, forKey: .warningMinutes),
            menuBarIcon: try c.decode(String.self, forKey: .menuBarIcon),
            menuBarTime: try c.decode(String.self, forKey: .menuBarTime),
            menuBarColors: try c.decode(Bool.self, forKey: .menuBarColors))
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(targetHour, forKey: .targetHour)
        try c.encode(targetMinute, forKey: .targetMinute)
        try c.encode(dayStartHour, forKey: .dayStartHour)
        try c.encode(dayStartMinute, forKey: .dayStartMinute)
        try c.encode(countsOvertime, forKey: .countsOvertime)
        try c.encode(workingDays, forKey: .workingDays)
        try c.encode(notifiesAtTarget, forKey: .notifiesAtTarget)
        try c.encode(warningMinutes, forKey: .warningMinutes)
        try c.encode(menuBarIcon, forKey: .menuBarIcon)
        try c.encode(menuBarTime, forKey: .menuBarTime)
        try c.encode(menuBarColors, forKey: .menuBarColors)
    }

    /// Equal when they agree on all that syncs: the notifications stay on each device.
    public static func == (a: SyncedSettings, b: SyncedSettings) -> Bool {
        (a.targetHour, a.targetMinute, a.dayStartHour, a.dayStartMinute, a.countsOvertime)
            == (b.targetHour, b.targetMinute, b.dayStartHour, b.dayStartMinute, b.countsOvertime)
            && a.workingDays == b.workingDays
            && (a.menuBarIcon, a.menuBarTime, a.menuBarColors) == (b.menuBarIcon, b.menuBarTime, b.menuBarColors)
    }

    /// What to do with the settings found in iCloud.
    public enum Decision: Equatable, Sendable { case apply, send, nothing }

    /// The newest change wins. When a Mac joins, iCloud wins: it holds what the other Macs use.
    /// The same change can still differ here, when a newer version of 5pm made it and this one does not know all its
    /// values. Sending it back would undo it on the other Macs.
    public static func decide(
        remote: SyncedSettings, remoteChangedAt: Date, local: SyncedSettings, localChangedAt: Date, joining: Bool
    ) -> Decision {
        if remote == local { return .nothing }
        if joining { return .apply }
        if remoteChangedAt == localChangedAt { return .nothing }
        return remoteChangedAt > localChangedAt ? .apply : .send
    }

    /// What to do with the settings that a paired iPhone or Watch sent. The newest change wins, and the iPhone wins a
    /// tie, such as before the first change. Only one of the two ever answers, so they can't go back and forth.
    public static func decideBetweenPair(
        remote: SyncedSettings, remoteChangedAt: Date, local: SyncedSettings, localChangedAt: Date, onWatch: Bool
    ) -> Decision {
        if remote == local { return .nothing }
        if remoteChangedAt == localChangedAt { return onWatch ? .apply : .send }
        return remoteChangedAt > localChangedAt ? .apply : .send
    }
}
