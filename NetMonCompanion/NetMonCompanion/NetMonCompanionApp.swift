//
//  NetMonCompanionApp.swift
//  NetMonCompanion
//
//  Main app entry point with SwiftData configuration
//

import SwiftUI
import SwiftData

@main
struct NetMonCompanionApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            LocalDevice.self,
            MonitoringTarget.self,
            TargetStatistics.self
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            // Fallback to in-memory if disk storage fails
            print("Failed to create persistent model container: \(error)")
            let inMemoryConfig = ModelConfiguration(
                schema: schema,
                isStoredInMemoryOnly: true
            )
            do {
                return try ModelContainer(for: schema, configurations: [inMemoryConfig])
            } catch {
                fatalError("Could not create ModelContainer: \(error)")
            }
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .accessibilityIdentifier("app_root")
        }
        .modelContainer(sharedModelContainer)
    }
}
