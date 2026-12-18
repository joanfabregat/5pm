import Combine
import FivePMCore
import Foundation
import WidgetKit

extension SettingsStore {
    /// Reloads the widgets and the complications after each change that shows in them, also one from another device.
    func reloadWidgetsOnChange() -> AnyCancellable {
        // @Published fires before the value is stored, so let the store write it first. The widgets read it from
        // the app group.
        $target.combineLatest($dayStart, $countsOvertime)
            .removeDuplicates { $0 == $1 }
            .dropFirst()
            .map { _ in }
            .merge(with: NotificationCenter.default
                .publisher(for: NSLocale.currentLocaleDidChangeNotification).map { _ in })
            .receive(on: DispatchQueue.main)
            .sink { WidgetCenter.shared.reloadAllTimelines() }
    }
}
