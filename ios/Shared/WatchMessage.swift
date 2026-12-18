import FivePMCore
import Foundation

/// The settings that the iPhone sends to the Watch, for WatchConnectivity. The Watch chooses its own look.
enum WatchMessage {
    /// The date tells the Watch which of two messages is the newer one.
    static func encode(_ settings: SyncedSettings, sentAt: Date) throws -> [String: Any] {
        ["settings": try JSONEncoder().encode(settings), "sentAt": sentAt]
    }

    static func decode(_ message: [String: Any]) -> (settings: SyncedSettings, sentAt: Date)? {
        guard let data = message["settings"] as? Data, let sentAt = message["sentAt"] as? Date,
            let settings = try? JSONDecoder().decode(SyncedSettings.self, from: data)
        else { return nil }
        return (settings, sentAt)
    }
}
