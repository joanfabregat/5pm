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
    // The same change, with a value that this version does not know.
    #expect(SyncedSettings.decide(remote: b, remoteChangedAt: late, local: a, localChangedAt: late, joining: false) == .nothing)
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
    // Each device keeps its own notifications.
    #expect(settings.warningMinutes == 0 && settings.menuBarIcon == .sun)
    withExtendedLifetime(watch) {}
}

@MainActor @Test func keepsNotificationsOnEachDevice() async throws {
    let settings = store()
    var changes = 0
    let watch = settings.syncedChanges.sink { changes += 1 }
    settings.notifiesAtTarget = true
    settings.warningMinutes = 30
    try await Task.sleep(for: .milliseconds(50))
    #expect(changes == 0 && settings.syncedChangedAt == .distantPast)

    var remote = settings.synced
    remote.notifiesAtTarget = false
    remote.warningMinutes = 0
    #expect(remote == settings.synced)
    remote.targetHour = 18
    settings.apply(remote, changedAt: late)
    #expect(settings.target == TargetTime(hour: 18))
    #expect(settings.notifiesAtTarget && settings.warningMinutes == 30)
    // Older versions still find them.
    #expect(try JSONDecoder().decode(SyncedSettings.self, from: JSONEncoder().encode(settings.synced)).warningMinutes == 30)
    withExtendedLifetime(watch) {}
}

@Test func pairedDevicesAgree() {
    let a = SyncedSettings.sample
    var b = a
    b.targetHour = 18
    for (phoneDate, watchDate) in [(early, late), (late, early), (early, early)] {
        let onPhone = SyncedSettings.decideBetweenPair(
            remote: b, remoteChangedAt: watchDate, local: a, localChangedAt: phoneDate, onWatch: false)
        let onWatch = SyncedSettings.decideBetweenPair(
            remote: a, remoteChangedAt: phoneDate, local: b, localChangedAt: watchDate, onWatch: true)
        // One takes the other's settings, and the other keeps its own.
        #expect(Set([onPhone, onWatch]) == [.apply, .send])
        #expect((onPhone == .apply) == (watchDate > phoneDate))
    }
    #expect(SyncedSettings.decideBetweenPair(
        remote: a, remoteChangedAt: late, local: a, localChangedAt: early, onWatch: true) == .nothing)
}

@MainActor @Test func startingValuesAreNotChanges() async throws {
    let settings = store()
    var changes = 0
    let watch = settings.syncedChanges.sink { changes += 1 }
    settings.suggest { $0.workingDays = [2, 3, 4] }
    try await Task.sleep(for: .milliseconds(50))
    #expect(settings.workingDays == [2, 3, 4] && changes == 0 && settings.syncedChangedAt == .distantPast)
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

@MainActor @Test func readsOlderSettings() throws {
    let old = #"{"targetHour":17,"targetMinute":30,"dayStartHour":9,"dayStartMinute":0,"countsOvertime":true,"workingDaysOnly":false,"notifiesAtTarget":true,"warningMinutes":0,"menuBarIcon":"sun","menuBarTime":"digits","menuBarColors":false}"#
    let settings = try JSONDecoder().decode(SyncedSettings.self, from: Data(old.utf8))
    #expect(settings.workingDays == Array(1...7) && settings.targetMinute == 30)
    let again = try JSONDecoder().decode(SyncedSettings.self, from: JSONEncoder().encode(SyncedSettings.sample))
    #expect(again == .sample)

    let store = store()
    var remote = store.synced
    remote.workingDays = [2, 3]
    store.apply(remote, changedAt: late)
    #expect(store.workingDays == [2, 3])
    remote.workingDays = [2, 8]
    store.apply(remote, changedAt: late)
    #expect(store.workingDays == [2, 3])
}

extension SyncedSettings {
    static let sample = SyncedSettings(
        targetHour: 17, targetMinute: 0, dayStartHour: 9, dayStartMinute: 0, countsOvertime: true,
        workingDays: Array(1...7), notifiesAtTarget: true, warningMinutes: 0, menuBarIcon: "sun", menuBarTime: "digits",
        menuBarColors: true)
}
