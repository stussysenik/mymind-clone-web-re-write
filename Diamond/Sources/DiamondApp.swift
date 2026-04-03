/// DiamondApp.swift
///
/// The app entry point. Configures the shared ModelContainer (SwiftData),
/// initializes the Metal device, and sets up the root view hierarchy.
///
/// TEACHES: How @main, WindowGroup, and modelContainer work together in SwiftUI 6.
///          The ModelContainer is shared between the main app and Share Extension
///          via an App Group container.
///
/// REFERENCES:
/// - WWDC23: "Meet SwiftData"
/// - WWDC24: "What's new in SwiftData"

import SwiftUI
import SwiftData
import Foundation

// MARK: - App Entry Point — configures SwiftData and launches the root view

// MARK: - @main guarded for SPM test compatibility
// WHY-NOT-JUST always use @main?
// Swift Package Manager test targets generate their own `main` entry point.
// Having two @main symbols causes a linker duplicate symbol error.
// In the Xcode project, DiamondApp.swift is the entry point.
// In SPM, the test runner provides its own.
#if !TESTING
@main
#endif
struct DiamondApp: App {

    // MARK: - Shared Model Container — single source of truth for all SwiftData models
    // WHY-NOT-JUST create the container inline in WindowGroup?
    // We need the same container configuration for both the main app and
    // the Share Extension. Extracting it to a static factory ensures consistency.
    // The App Group container path is shared via entitlements.
    let modelContainer: ModelContainer

    init() {
        do {
            modelContainer = try Self.makeModelContainer()
        } catch {
            // MEM: fatalError is appropriate here — the app cannot function without
            // its database. In production, this would be caught by crash reporting.
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(modelContainer)
    }
}

extension DiamondApp {
    private static let appGroupIdentifier = "group.com.diamond.app"

    static func makeModelContainer() throws -> ModelContainer {
        let schema = Schema([
            Card.self,
            Space.self,
        ])

        if ProcessInfo.processInfo.arguments.contains("--ui-testing")
            || ProcessInfo.processInfo.environment["DIAMOND_IN_MEMORY_STORE"] == "1" {
            let inMemoryConfig = ModelConfiguration(
                "DiamondUITesting",
                schema: schema,
                isStoredInMemoryOnly: true
            )
            return try ModelContainer(for: schema, configurations: [inMemoryConfig])
        }

        let fileManager = FileManager.default

        if let groupContainerURL = fileManager.containerURL(
            forSecurityApplicationGroupIdentifier: appGroupIdentifier
        ) {
            let sharedStoreURL = groupContainerURL
                .appendingPathComponent("Library", isDirectory: true)
                .appendingPathComponent("Application Support", isDirectory: true)
                .appendingPathComponent("Diamond.sqlite")
            let sharedConfig = ModelConfiguration(
                "Diamond",
                schema: schema,
                url: sharedStoreURL
            )
            return try ModelContainer(for: schema, configurations: [sharedConfig])
        }

        // During local simulator and generated-project work, the app group
        // entitlement may not be installed yet. Fall back to an app-local
        // store so the app can still launch and be smoke-tested.
        let applicationSupportURL = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let localDirectoryURL = applicationSupportURL.appendingPathComponent(
            "DiamondLocal",
            isDirectory: true
        )
        try fileManager.createDirectory(
            at: localDirectoryURL,
            withIntermediateDirectories: true
        )
        let localConfig = ModelConfiguration(
            "DiamondLocal",
            schema: schema,
            url: localDirectoryURL.appendingPathComponent("Diamond.sqlite")
        )
        return try ModelContainer(for: schema, configurations: [localConfig])
    }
}
