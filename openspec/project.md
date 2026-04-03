# Diamond — Native SwiftUI Rewrite

## Purpose

A local-first visual bookmarking and knowledge management app for iOS, built with SwiftUI and Metal. Users save content from any URL via Share Sheet, the app enriches it on-device using Core ML models (classification, tagging, embeddings), and retrieves it through on-device hybrid search. Privacy-first: all data and ML inference stays on the user's iPhone. Optional Elixir backend sync for multi-device.

## Source System

The original web implementation lives at `../redwood-mymind-clone-web` and defines the core data model, enrichment pipeline stages, search scoring logic, and platform detection rules that this native app must replicate.

## Core Loop

1. **Capture** — Share Sheet extension or in-app URL paste, card created instantly on-device
2. **Enrich** — On-device pipeline: scrape (URLSession) → classify (Core ML) → tag → embed (NLEmbedding/Core ML) → store (SwiftData)
3. **Retrieve** — On-device hybrid search: full-text (Spotlight/NSPredicate) + vector similarity (vDSP/Accelerate)
4. **Display** — Metal-backed masonry grid with spring physics animations at 120fps (ProMotion)

## Constraints

- iOS 18+ (SwiftUI 6, SwiftData, Metal 3)
- On-device ML only — no cloud API calls for classification or embeddings
- Privacy-first: no user data leaves the device unless sync is explicitly enabled
- Must support all card types from source: article, image, note, product, book, video, audio, social, movie, website
- Target: WWDC Apple Student Developer Scholarship quality — top 0.01% craft
- Performance: app launch < 500ms, grid scroll 120fps, search results < 50ms
