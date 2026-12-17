import Combine
import FivePMCore
import Foundation

#if Updater
import Sparkle

/// Checks for updates quietly, when the app opens and then daily. The app shows what it finds, and Sparkle's own
/// windows only open once an update is asked for.
@MainActor
final class Updater: NSObject, ObservableObject, SPUUpdaterDelegate {
    enum Status { case idle, checking, upToDate, failed }

    @Published private(set) var status = Status.idle
    @Published private(set) var availableVersion: String?
    /// Whether Sparkle's own windows may be open.
    @Published private(set) var isInstalling = false
    private let settings: SettingsStore
    private var controller: SPUStandardUpdaterController?
    private var showsResult = false
    private var lastCheck: Date?
    private var betaFeed: String?

    var isEnabled: Bool { controller != nil }

    init(settings: SettingsStore) { self.settings = settings }

    /// Does nothing in builds without a public key, which cannot verify updates.
    func start() {
        guard Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") != nil else { return }
        let controller = SPUStandardUpdaterController(
            startingUpdater: false, updaterDelegate: self, userDriverDelegate: nil)
        do { try controller.updater.start() } catch {
            NSLog("Could not start the updater: \(error)")
            return
        }
        self.controller = controller
        Task {
            try? await Task.sleep(for: .seconds(3))
            while true {
                // A failed check does not count, so it runs again within the hour.
                let isDue = lastCheck.map { $0.timeIntervalSinceNow < -24 * 3600 } ?? true
                if settings.checksForUpdates, isDue { check(showsResult: false) }
                try? await Task.sleep(for: .seconds(3600))
            }
        }
    }

    func check(showsResult: Bool) {
        guard let updater = controller?.updater, status != .checking, !updater.sessionInProgress else { return }
        self.showsResult = showsResult
        status = .checking
        Task {
            await findBetaFeed()
            updater.checkForUpdateInformation()
        }
    }

    /// Looks for the feed again: a newer beta may be out since the last check.
    func installUpdate() {
        isInstalling = true
        Task {
            await findBetaFeed()
            controller?.updater.checkForUpdates()
        }
    }

    private func findBetaFeed() async {
        if Bundle.main.shortVersion.contains("-") { betaFeed = await ReleaseFeed.newest() ?? betaFeed }
    }

    /// The feed in Info.plist is that of the latest full release. Betas also look at the betas.
    func feedURLString(for updater: SPUUpdater) -> String? { betaFeed }

    func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        availableVersion = item.displayVersionString
    }

    func updaterDidNotFindUpdate(_ updater: SPUUpdater, error: any Error) { availableVersion = nil }

    func updater(
        _ updater: SPUUpdater, userDidMake choice: SPUUserUpdateChoice, forUpdate item: SUAppcastItem,
        state: SPUUserUpdateState
    ) {
        if choice == .skip { availableVersion = nil }
    }

    func updater(_ updater: SPUUpdater, didFinishUpdateCycleFor updateCheck: SPUUpdateCheck, error: (any Error)?) {
        guard updateCheck == .updateInformation else {
            isInstalling = false
            return
        }
        // Sparkle ignores a request to install while it is still checking.
        if isInstalling { Task { controller?.updater.checkForUpdates() } }
        let error = error as NSError?
        let isUpToDate = error?.code == Int(SUError.noUpdateError.rawValue)
        if error == nil || isUpToDate { lastCheck = .now }
        guard showsResult, error != nil else {
            status = .idle
            return
        }
        status = isUpToDate ? .upToDate : .failed
        Task {
            try? await Task.sleep(for: .seconds(3))
            if status != .checking { status = .idle }
        }
    }
}

/// Finds the update feed of the newest release, betas included: GitHub's "latest" address leaves those out.
struct ReleaseFeed: Decodable {
    struct Asset: Decodable {
        let name: String
        let browser_download_url: String
    }
    let assets: [Asset]

    static func newest() async -> String? {
        let url = URL(string: "https://api.github.com/repos/joanfabregat/5pm/releases?per_page=10")!
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        guard let (data, _) = try? await URLSession.shared.data(for: request) else { return nil }
        return newest(in: data)
    }

    /// GitHub lists the newest release first.
    static func newest(in data: Data) -> String? {
        let releases = try? JSONDecoder().decode([ReleaseFeed].self, from: data)
        return releases?.lazy.flatMap(\.assets).first { $0.name == "appcast.xml" }?.browser_download_url
    }
}
#else
/// The App Store installs updates itself.
@MainActor
final class Updater: ObservableObject {
    enum Status { case idle, checking, upToDate, failed }

    let status = Status.idle
    @Published private(set) var availableVersion: String?
    @Published private(set) var isInstalling = false
    let isEnabled = false

    init(settings: SettingsStore) {}
    func start() {}
    func check(showsResult: Bool) {}
    func installUpdate() {}
}
#endif

extension Updater {
    var statusText: String? {
        switch status {
        case .idle: availableVersion.map { "Version \($0) is available" }
        case .checking: "Checking…"
        case .upToDate: "You’re up to date"
        case .failed: "Could not check for updates"
        }
    }
}
