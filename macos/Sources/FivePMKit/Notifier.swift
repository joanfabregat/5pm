import Combine
import FivePMCore
import UserNotifications

/// Keeps the scheduled notifications in line with the settings. The system delivers them, even when the app is closed.
@MainActor
public final class Notifier: NSObject, ObservableObject {
    public enum Permission: Sendable { case allowed, undecided, denied }

    @Published public private(set) var permission = Permission.allowed
    /// Whether another device sends this one its notifications. They would arrive twice.
    @Published public var isHandledElsewhere = false
    /// Whether to wait before asking for permission, while the welcome shows: it asks once the user has seen what
    /// the notifications are. They are scheduled meanwhile if already allowed.
    public var defersPermission = false {
        didSet { if oldValue, !defersPermission { checkPermission() } }
    }
    private let settings: SettingsStore
    private var settingsChanges: AnyCancellable?
    private var isAsking = false
    private var reminders: [Reminder] { isHandledElsewhere ? [] : settings.reminders }

    public init(settings: SettingsStore) { self.settings = settings }

    public func start() {
        UNUserNotificationCenter.current().delegate = self
        settingsChanges = settings.objectWillChange.merge(with: $isHandledElsewhere.map { _ in })
            .receive(on: DispatchQueue.main)  // Wait until the values have changed.
            .prepend(())
            .compactMap { [weak self] in self?.reminders }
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
        guard permission == .undecided, !reminders.isEmpty, !isAsking, !defersPermission else { return }
        isAsking = true
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        isAsking = false
        await schedule()
    }

    /// Reads whether notifications are allowed, without scheduling or asking.
    public func readPermission() async {
        permission = await Self.currentPermission()
    }

    /// Schedules what the settings ask for now, without asking for permission.
    public func schedule() async {
        permission = await Self.currentPermission()
        replaceScheduled(with: permission == .allowed ? reminders : [])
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
