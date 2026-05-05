import WidgetKit
import SwiftUI

@main
struct SpendSmartWidgetBundle: WidgetBundle {
    var body: some Widget {
        SpendSmartSmallWidget()
        SpendSmartMediumWidget()
        SpendSmartLockWidget()
        SpendSmartWidgetControl()
        SpendSmartWidgetLiveActivity()
    }
}
