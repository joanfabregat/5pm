import Foundation
import Testing
@testable import FivePMCore

private let early = Date(timeIntervalSince1970: 1_000), late = Date(timeIntervalSince1970: 2_000)

@MainActor private func store() -> SettingsStore {
    let name = "sync-tests-\(UUID())"
    return SettingsStore(defaults: UserDefaults(suiteName: name)!)
}

@Test func newestChangeWins() {
    var a = SyncedSettings.sample, b = SyncedSettings.sample
    b.targetHour = 18
    #expect(SyncedSettings.decide(remote: b, remoteChangedAt: late, local: a, localChangedAt: early, joining: false) == .apply)
    #expect(SyncedSettings.decide(remote: b, remoteChangedAt: early, local: a, localChangedAt: late, joining: false) == .send)
    #expect(SyncedSettings.decide(remote: a, remoteChangedAt: early, local: a, localChangedAt: late, joining: false) == .nothing)
    a.menuBarColors.toggle()
    #expect(SyncedSettings.decide(remote: b, remoteChangedAt: early, local: a, localChangedAt: late, joining: true) == .apply)
}

@MainActor @Test func notesLocalChangesOnly() async throws {
    let settings = store()
    var changes = 0
    let watch = settings.syncedChanges.sink { changes += 1 }
    settings.alwaysOnTop = true  // Not synced.
    try await Task.sleep(for: .milliseconds(50))
    #expect(changes == 0 && settings.syncedChangedAt == .distantPast)

    settings.target = TargetTime(hour: 18)
    try await Task.sleep(for: .milliseconds(50))
    #expect(changes == 1 && settings.syncedChangedAt > early)

    var remote = settings.synced
    remote.warningMinutes = 15
    remote.menuBarIcon = "moon-from-the-future"
    settings.apply(remote, changedAt: late)
    try await Task.sleep(for: .milliseconds(50))
    #expect(changes == 1 && settings.syncedChangedAt == late)
    #expect(settings.warningMinutes == 15 && settings.menuBarIcon == .sun)
    withExtendedLifetime(watch) {}
}

@MainActor @Test func keepsTheTimerVisible() {
    let settings = store()
    var remote = settings.synced
    remote.menuBarIcon = "none"
    remote.menuBarTime = "hidden"
    remote.targetHour = 99
    settings.apply(remote, changedAt: late)
    #expect(settings.menuBarIcon == MenuBarIcon.none && settings.menuBarTime == .digits)
    #expect(settings.target == TargetTime())
}

extension SyncedSettings {
    static let sample = SyncedSettings(
        targetHour: 17, targetMinute: 0, dayStartHour: 9, dayStartMinute: 0, countsOvertime: true,
        workingDaysOnly: false, notifiesAtTarget: true, warningMinutes: 0, menuBarIcon: "sun", menuBarTime: "digits",
        menuBarColors: true)
}
