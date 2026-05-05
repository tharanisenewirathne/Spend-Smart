import WidgetKit
import SwiftUI

// Add this target in Xcode: File > New > Target > Widget Extension
// Set bundle ID to: com.tharani.Spend-Smart.Widget
// Add AppGroupConstants.swift to this target's membership
// Enable App Groups capability with: group.com.spendsmart.app

@main
struct SpendSmartWidgetBundle: WidgetBundle {
    var body: some Widget {
        SmallWidget()
        MediumWidget()
        LockScreenWidget()
    }
}

struct SmallWidget: Widget {
    let kind = "SmallWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SpendSmartProvider()) { entry in
            SmallWidgetView(entry: entry)
                .containerBackground(Color(hex: "#0F172A"), for: .widget)
        }
        .configurationDisplayName("Today's Spending")
        .description("See how much you've spent today.")
        .supportedFamilies([.systemSmall])
    }
}

struct MediumWidget: Widget {
    let kind = "MediumWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SpendSmartProvider()) { entry in
            MediumWidgetView(entry: entry)
                .containerBackground(Color(hex: "#0F172A"), for: .widget)
        }
        .configurationDisplayName("Budget Overview")
        .description("See your monthly budget at a glance.")
        .supportedFamilies([.systemMedium])
    }
}

struct LockScreenWidget: Widget {
    let kind = "LockScreenWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SpendSmartProvider()) { entry in
            LockScreenWidgetView(entry: entry)
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("Spending Summary")
        .description("Quick spending overview on lock screen.")
        .supportedFamilies([.accessoryRectangular])
    }
}
