import Combine
import FivePMCore
import UserNotifications

/// Keeps the scheduled notifications in line with the settings. The system delivers them, even when the app is closed.
@MainActor
public final class Notifier: NSObject, ObservableObject {
    public enum Permission: Sendable { case allowed, undecided, denied }

    @Published public private(set) var permission = Permission.allowed
    private let settings: SettingsStore
    private var settingsChanges: AnyCancellable?
    private var isAsking = false

    public init(settings: SettingsStore) { self.settings = settings }

    public func start() {
        UNUserNotificationCenter.current().delegate = self
        settingsChanges = settings.objectWillChange
            .receive(on: DispatchQueue.main)  // Wait until the values have changed.
            .prepend(())
            .map { [settings] in settings.reminders }
            .removeDuplicates()
            .sink { [weak self] _ in Task { await self?.update() } }
    }

    /// Looks again after the user may have allowed or blocked notifications in the system settings.
    public func checkPermission() {
        Task {
            let current = await Self.currentPermission()
            if current != permission || current == .undecided { await update() }
        }
    }

    private func update() async {
        await schedule()
        // The system refuses a second request while the first one waits for an answer.
        guard permission == .undecided, !settings.reminders.isEmpty, !isAsking else { return }
        isAsking = true
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        isAsking = false
        await schedule()
    }

    private func schedule() async {
        permission = await Self.currentPermission()
        replaceScheduled(with: permission == .allowed ? settings.reminders : [])
    }

    private static func currentPermission() async -> Permission {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .notDetermined: .undecided
        case .denied: .denied
        default: .allowed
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
    /// Without this, nothing shows while the app is in front.
    public nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions { [.banner, .sound] }
}
