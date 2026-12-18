import Foundation

/// The settings that follow the user from Mac to Mac. The window, the mode and the updates stay on each Mac.
public struct SyncedSettings: Codable, Equatable, Sendable {
    public var targetHour, targetMinute: Int
    public var dayStartHour, dayStartMinute: Int
    public var countsOvertime: Bool
    public var workingDaysOnly: Bool
    public var notifiesAtTarget: Bool
    public var warningMinutes: Int
    public var menuBarIcon: String
    public var menuBarTime: String
    public var menuBarColors: Bool

    /// What to do with the settings found in iCloud.
    public enum Decision: Equatable, Sendable { case apply, send, nothing }

    /// The newest change wins. When a Mac joins, iCloud wins: it holds what the other Macs use.
    public static func decide(
        remote: SyncedSettings, remoteChangedAt: Date, local: SyncedSettings, localChangedAt: Date, joining: Bool
    ) -> Decision {
        if remote == local { return .nothing }
        if joining { return .apply }
        return remoteChangedAt > localChangedAt ? .apply : .send
    }
}
