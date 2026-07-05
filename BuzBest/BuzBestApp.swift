//
//  BuzBestApp.swift
//  BuzBest
//
//  Created by abc on 2026-07-04.
//

import SwiftUI
import CoreData

@main
struct BuzBestApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
