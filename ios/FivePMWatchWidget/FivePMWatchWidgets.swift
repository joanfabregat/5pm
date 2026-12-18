import FivePMCore
import FivePMWidgetUI
import SwiftUI
import WidgetKit

/// The complications: the countdown and the sun path in the large place, the countdown in one line, and the dial
/// in the round and corner places.
@main
struct FivePMWatchWidgets: WidgetBundle {
    init() { SpaceGrotesk.register() }

    var body: some Widget {
        CountdownWidget()
        SunPathWidget()
        DialWidget()
    }
}
