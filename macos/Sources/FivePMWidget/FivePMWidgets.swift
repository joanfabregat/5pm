import FivePMCore
import FivePMWidgetUI
import SwiftUI
import WidgetKit

@main
struct FivePMWidgets: WidgetBundle {
    init() { SpaceGrotesk.register() }

    var body: some Widget {
        SunsetWidget()
        SunPathWidget()
        DialWidget()
        HourDotsWidget()
        CountdownWidget()
    }
}
