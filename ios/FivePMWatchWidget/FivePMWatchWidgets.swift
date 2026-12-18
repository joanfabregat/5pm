import FivePMCore
import FivePMWidgetUI
import SwiftUI
import WidgetKit

/// The complications: the countdown in the large and one-line places, and the dial in the round and corner ones.
@main
struct FivePMWatchWidgets: WidgetBundle {
    init() { SpaceGrotesk.register() }

    var body: some Widget {
        CountdownWidget()
        DialWidget()
    }
}
