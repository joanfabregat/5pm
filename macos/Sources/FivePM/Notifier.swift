import Combine
import FivePMCore
import UserNotifications

/// Keeps the scheduled notifications in line with the settings. macOS delivers them, even when the app is closed.
@MainActor
final class Notifier: NSObject, ObservableObject {
    /// Whether the user turned the app's notifications off in System Settings.
    @Published private(set) var isBlocked = false
    private let settings: SettingsStore
    private var settingsChanges: AnyCancellable?
    private var scheduling: Task<Void, Never>?

    init(settings: SettingsStore) { self.settings = settings }

    func start() {
        UNUserNotificationCenter.current().delegate = self
        settingsChanges = settings.objectWillChange
            .receive(on: DispatchQueue.main)  // Wait until the values have changed.
            .prepend(())
            .map { [settings] in settings.reminders }
            .removeDuplicates()
            .sink { [weak self] in self?.schedule($0) }
    }

    /// Tries again after the user may have allowed notifications in System Settings.
    func retryIfBlocked() {
        if isBlocked { schedule(settings.reminders) }
    }

    private func schedule(_ reminders: [Reminder]) {
        scheduling?.cancel()
        scheduling = Task {
            // Only asks the first time, so never before the user turns a notification on.
            let allowed = reminders.isEmpty ? true
                : (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]))
                    ?? false
            guard !Task.isCancelled else { return }
            isBlocked = !allowed
            replaceScheduled(with: reminders)
        }
    }

    private func replaceScheduled(with reminders: [Reminder]) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        for (index, reminder) in reminders.enumerated() {
            let content = UNMutableNotificationContent()
            content.title = reminder.title
            content.body = reminder.body
            content.sound = .default
            center.add(UNNotificationRequest(
                identifier: "reminder-\(index)", content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: reminder.time, repeats: true)))
        }
    }
}

extension Notifier: UNUserNotificationCenterDelegate {
    /// Without this, macOS shows nothing while the app is in front.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions { [.banner, .sound] }
}
