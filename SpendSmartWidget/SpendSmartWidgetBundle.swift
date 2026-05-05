//
//  SpendSmartWidgetBundle.swift
//  SpendSmartWidget
//
//  Created by R P DESHITHA on 2026-05-05.
//

import WidgetKit
import SwiftUI

@main
struct SpendSmartWidgetBundle: WidgetBundle {
    var body: some Widget {
        SpendSmartWidget()
        SpendSmartWidgetControl()
        SpendSmartWidgetLiveActivity()
    }
}
