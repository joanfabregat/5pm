#if Updater
import Sparkle

/// Checks for updates quietly and leaves the installation to Sparkle's own windows.
@MainActor
final class Updater: NSObject, ObservableObject, SPUUpdaterDelegate {
    enum Status { case idle, checking, upToDate, failed }

    @Published private(set) var status = Status.idle
    @Published private(set) var availableVersion: String?
    private var controller: SPUStandardUpdaterController?
    private var showsResult = false

    var isEnabled: Bool { controller != nil }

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
            check(showsResult: false)
        }
    }

    func check(showsResult: Bool) {
        guard let updater = controller?.updater, !updater.sessionInProgress else { return }
        self.showsResult = showsResult
        status = .checking
        updater.checkForUpdateInformation()
    }

    func installUpdate() {
        availableVersion = nil
        controller?.updater.checkForUpdates()
    }

    func dismissUpdate() { availableVersion = nil }

    func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        if status == .checking { availableVersion = item.displayVersionString }
    }

    func updater(_ updater: SPUUpdater, didFinishUpdateCycleFor updateCheck: SPUUpdateCheck, error: (any Error)?) {
        guard updateCheck == .updateInformation else { return }
        guard showsResult, let error = error as NSError? else {
            status = .idle
            return
        }
        status = error.code == Int(SUError.noUpdateError.rawValue) ? .upToDate : .failed
        Task {
            try? await Task.sleep(for: .seconds(3))
            if status != .checking { status = .idle }
        }
    }
}
#else
import Combine

/// The App Store installs updates itself.
@MainActor
final class Updater: ObservableObject {
    enum Status { case idle, checking, upToDate, failed }

    let status = Status.idle
    let availableVersion: String? = nil
    let isEnabled = false

    func start() {}
    func check(showsResult: Bool) {}
    func installUpdate() {}
    func dismissUpdate() {}
}
#endif
