// swift-tools-version: 6.0
/// Package.swift
///
/// Swift Package Manager manifest for the Diamond iOS app.
/// This package structure is used for development and testing.
/// The Xcode project (Diamond.xcodeproj) wraps this for device builds,
/// Metal shader compilation, and App Group entitlements.
///
/// TEACHES: How to structure a Swift 6 package with strict concurrency,
///          Metal shader dependencies, and test targets.

import PackageDescription

let package = Package(
    name: "Diamond",
    platforms: [
        .iOS(.v18),
        .macOS(.v15)
    ],
    products: [
        .library(name: "Diamond", targets: ["Diamond"]),
    ],
    dependencies: [
        // WHY-NOT-JUST use Foundation's XMLParser for HTML?
        // XMLParser requires well-formed XML. Real-world HTML is messy (unclosed tags,
        // nested tables, malformed attributes). SwiftSoup handles broken HTML gracefully,
        // matching the behavior of the source project's Cheerio parser.
        .package(url: "https://github.com/scinfu/SwiftSoup.git", from: "2.7.0"),
    ],
    targets: [
        .target(
            name: "Diamond",
            dependencies: ["SwiftSoup"],
            path: "Sources",
            resources: [
                .process("Resources")
            ],
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency"),
                .define("TESTING", .when(configuration: .debug))
            ]
        ),
        .testTarget(
            name: "DiamondTests",
            dependencies: ["Diamond"],
            path: "Tests/DiamondTests"
        ),
    ]
)
