## Why

The current RedwoodJS web app requires a network connection for every operation: saving a card hits a GraphQL endpoint, enrichment runs on a remote Elixir sidecar, search queries a remote PostgreSQL database. On an iPhone with spotty cellular, the app feels broken. Worse, every URL the user saves, every tag generated, every search query flows through remote servers — the user's creative brain is stored on someone else's computer.

A native SwiftUI app with on-device ML inverts this entirely. Cards save to SwiftData in microseconds. Classification runs on the Neural Engine via Core ML — faster than any API call and completely private. Vector search uses the Accelerate framework's vDSP operations on the same embeddings, no network needed. Metal shaders render the masonry grid at 120fps on ProMotion displays. The app works fully offline, launches in under 500ms, and never sends user data to a server unless they opt into multi-device sync.

The Elixir backend shifts from "required infrastructure" to "optional sync layer" — its fault-tolerant OTP supervision now orchestrates multi-device state reconciliation instead of single-user enrichment.

## What Changes

- Replace the web frontend (React, Apollo, GraphQL, Tailwind) with a native SwiftUI app using Metal-backed rendering for the masonry card grid.
- Replace server-side AI enrichment (GLM, DSPy, Gemini) with on-device Core ML models for classification, tagging, and embedding generation — zero network dependency.
- Replace PostgreSQL + pgvector with SwiftData for local persistence and Accelerate/vDSP for on-device vector similarity search.
- Replace Supabase Auth with Apple Sign In + Keychain for local identity and optional iCloud sync.
- Repurpose the Elixir GenStage pipeline as an optional sync service for multi-device card reconciliation (not enrichment).
- Replace Playwright E2E tests with XCTest + XCUITest with Metal performance assertions and Instruments profiling targets.

## Capabilities

### New Capabilities
- `swiftui-capture-flow`: Share Sheet extension + in-app URL input for instant card creation with haptic feedback and spring animations.
- `on-device-enrichment`: Core ML classification pipeline running on Neural Engine — scrape → classify → tag → embed, fully offline.
- `metal-rendered-grid`: Metal shader-powered masonry layout with 120fps spring physics, gesture-driven interactions, and ProMotion support.
- `local-first-storage`: SwiftData persistence with on-device vector search (vDSP), full-text search (NSPredicate/Spotlight), and optional Elixir sync.
- `on-device-search`: Hybrid retrieval combining NLEmbedding vector similarity with full-text matching, all computed locally in < 50ms.
- `xctest-verification`: XCTest unit tests + XCUITest UI tests with Metal frame timing assertions and Instruments integration.

### Modified Capabilities
- None (ground-up native rewrite; the Elixir backend is repurposed but not modified).

## Impact

- **Removed**: Entire web stack (React, RedwoodJS, Apollo, GraphQL, Tailwind, DaisyUI, Playwright, Node.js API layer).
- **Removed**: Cloud AI dependency for enrichment (GLM, DSPy, Gemini APIs).
- **Preserved**: Core data model semantics (Card types, tag system, enrichment stages), platform detection logic (20+ platforms), tag normalization rules, search scoring weights.
- **Repurposed**: Elixir GenStage pipeline becomes optional multi-device sync coordinator.
- **New**: SwiftUI views, Metal shaders, Core ML models, SwiftData schema, Accelerate vector ops, Share Sheet extension, Apple Sign In.
