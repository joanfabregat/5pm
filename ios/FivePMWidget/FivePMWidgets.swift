import FivePMCore
import FivePMWidgetUI
import SwiftUI
import WidgetKit

/// The same widgets as on the Mac. The countdown and the dial also fit the Lock Screen. The Live Activity is
/// iOS only.
@main
struct FivePMWidgets: WidgetBundle {
    init() { SpaceGrotesk.register() }

    var body: some Widget {
        SunsetWidget()
        SunPathWidget()
        DialWidget()
        HourDotsWidget()
        CountdownWidget()
        CountdownLiveActivity()
    }
}
