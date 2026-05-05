import WidgetKit
import SwiftUI

struct SpendSmartSmallWidget: Widget {
    let kind = "SpendSmartSmallWidget"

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

struct SpendSmartMediumWidget: Widget {
    let kind = "SpendSmartMediumWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SpendSmartProvider()) { entry in
            MediumWidgetView(entry: entry)
                .containerBackground(Color(hex: "#0F172A"), for: .widget)
        }
        .configurationDisplayName("Monthly Budget")
        .description("Track your monthly spending against budget.")
        .supportedFamilies([.systemMedium])
    }
}

struct SpendSmartLockWidget: Widget {
    let kind = "SpendSmartLockWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SpendSmartProvider()) { entry in
            LockScreenWidgetView(entry: entry)
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("Spending Summary")
        .description("Quick spending summary on your lock screen.")
        .supportedFamilies([.accessoryRectangular])
    }
}
