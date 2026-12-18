#if canImport(AppKit)
import AppKit
#else
import UIKit
#endif

/// Words and calls that depend on the device the app runs on.
@MainActor
public enum Device {
    /// "Mac", "iPhone" or "iPad", for messages such as "this Mac's iCloud account".
    public static var name: String {
        #if os(macOS)
        "Mac"
        #else
        UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone"
        #endif
    }

    /// Where the user changes system settings.
    public static let settingsApp = {
        #if os(macOS)
        "System Settings"
        #else
        "Settings"
        #endif
    }()

    /// Lets the app receive silent pushes, such as CloudKit's. Nothing is shown, so the user isn't asked.
    static func registerForRemoteNotifications() {
        #if os(macOS)
        NSApplication.shared.registerForRemoteNotifications()
        #else
        UIApplication.shared.registerForRemoteNotifications()
        #endif
    }
}
