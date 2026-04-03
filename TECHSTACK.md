# Tech Stack

## Runtime

- Swift 6
- SwiftUI
- SwiftData
- NaturalLanguage
- Accelerate
- SwiftSoup

## Native Tooling

- Xcode 26.4
- XcodeGen for deterministic project generation
- Flowdeck for native build, run, logs, simulator, and test workflows
- Maestro for simulator smoke flows

## Testing

- Swift Testing for fast logic and service tests
- XCTest / XCUITest for app-level native checks
- Maestro for black-box smoke automation

## Intelligence Layer

Current active path:

- Apple Natural Language embeddings
- local scraping via `URLSession` + `SwiftSoup`
- deterministic heuristic tag extraction

Prepared but not yet fully activated:

- Core ML asset-backed enrichment
- Gemma 4 converted local model assets

## Project Generation

The app is authored as a Swift package plus XcodeGen project spec. This keeps logic highly testable while still enabling native app workflows through a generated Xcode project.

