//
//  SpendSmartWidgetLiveActivity.swift
//  SpendSmartWidget
//
//  Created by R P DESHITHA on 2026-05-05.
//

import ActivityKit
import WidgetKit
import SwiftUI

struct SpendSmartWidgetAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        // Dynamic stateful properties about your activity go here!
        var emoji: String
    }

    // Fixed non-changing properties about your activity go here!
    var name: String
}

struct SpendSmartWidgetLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SpendSmartWidgetAttributes.self) { context in
            // Lock screen/banner UI goes here
            VStack {
                Text("Hello \(context.state.emoji)")
            }
            .activityBackgroundTint(Color.cyan)
            .activitySystemActionForegroundColor(Color.black)

        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded UI goes here.  Compose the expanded UI through
                // various regions, like leading/trailing/center/bottom
                DynamicIslandExpandedRegion(.leading) {
                    Text("Leading")
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("Trailing")
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Bottom \(context.state.emoji)")
                    // more content
                }
            } compactLeading: {
                Text("L")
            } compactTrailing: {
                Text("T \(context.state.emoji)")
            } minimal: {
                Text(context.state.emoji)
            }
            .widgetURL(URL(string: "http://www.apple.com"))
            .keylineTint(Color.red)
        }
    }
}

extension SpendSmartWidgetAttributes {
    fileprivate static var preview: SpendSmartWidgetAttributes {
        SpendSmartWidgetAttributes(name: "World")
    }
}

extension SpendSmartWidgetAttributes.ContentState {
    fileprivate static var smiley: SpendSmartWidgetAttributes.ContentState {
        SpendSmartWidgetAttributes.ContentState(emoji: "😀")
     }
     
     fileprivate static var starEyes: SpendSmartWidgetAttributes.ContentState {
         SpendSmartWidgetAttributes.ContentState(emoji: "🤩")
     }
}

#Preview("Notification", as: .content, using: SpendSmartWidgetAttributes.preview) {
   SpendSmartWidgetLiveActivity()
} contentStates: {
    SpendSmartWidgetAttributes.ContentState.smiley
    SpendSmartWidgetAttributes.ContentState.starEyes
}
