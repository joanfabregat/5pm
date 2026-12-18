import FivePMCore
import Foundation

/// How the countdown screen looks. An iPhone and an iPad each keep their own choice, and a Watch follows its
/// iPhone.
enum ScreenDesign: String, CaseIterable {
    /// The time over the day's arc, with the sea under its horizon.
    case arc
    /// The Sunset widget's scene: the sun goes down into the sea as the day ends.
    case sunset

    static let key = "screenDesign"
}

/// What the iPhone sends to the Watch, which has no settings of its own.
struct WatchSettings: Equatable, Sendable {
    var settings: SyncedSettings
    var design: ScreenDesign
    var theme: SkyTheme

    init(settings: SyncedSettings, design: ScreenDesign, theme: SkyTheme) {
        (self.settings, self.design, self.theme) = (settings, design, theme)
    }

    init?(message: [String: Any]) {
        guard let data = message["settings"] as? Data,
            let settings = try? JSONDecoder().decode(SyncedSettings.self, from: data)
        else { return nil }
        self.init(
            settings: settings,
            design: (message["design"] as? String).flatMap(ScreenDesign.init) ?? .arc,
            theme: (message["theme"] as? String).flatMap(SkyTheme.init) ?? .forNewUsers)
    }

    /// For WatchConnectivity. The date tells the Watch which of two messages is the newer one.
    func message(sentAt: Date) throws -> [String: Any] {
        [
            "settings": try JSONEncoder().encode(settings), "design": design.rawValue, "theme": theme.rawValue,
            "sentAt": sentAt,
        ]
    }
}
