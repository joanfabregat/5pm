#if canImport(AppKit)
import AppKit
#elseif os(watchOS)
import WatchKit
#else
import UIKit
#endif

/// Words and calls that depend on the device the app runs on.
@MainActor
public enum Device {
    /// "Mac", "iPhone", "iPad" or "Apple Watch", for messages such as "this Mac's iCloud account".
    public static var name: String {
        #if os(macOS)
        "Mac"
        #elseif os(watchOS)
        "Apple Watch"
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
        #elseif os(watchOS)
        WKApplication.shared().registerForRemoteNotifications()
        #else
        UIApplication.shared.registerForRemoteNotifications()
        #endif
    }
}
