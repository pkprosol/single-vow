//
//  Single_VowApp.swift
//  Single Vow
//
//  Created by Piotr Prosol on 12/28/25.
//

import SwiftUI
import SwiftData

@main
struct Single_VowApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Vow.self,
            IntervalReward.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
