//
//  Spend_SmartApp.swift
//  Spend Smart
//
//  Created by R P DESHITHA on 2026-05-05.
//

import SwiftUI
import CoreData

@main
struct Spend_SmartApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
