# xctest-verification

XCTest unit tests + XCUITest UI tests with Metal frame timing assertions and Instruments profiling integration.

## ADDED Requirements

### Requirement: XCTest Unit Test Coverage

The app MUST have XCTest unit tests covering:
- Platform detection logic (URL → platform type)
- Tag normalization and sanitization (stopwords, blocked tags, aesthetic vocabulary)
- Search scoring (keyword weights, hybrid blending formula)
- Card type classification fallback chain
- Embedding vector operations (cosine similarity, Jaccard)

#### Scenario: Platform detection unit tests

- **Given** a URL `https://twitter.com/user/status/123`
- **When** the platform detector runs
- **Then** it returns `.twitter` with color `#000000`
- **And** all 20+ platform URLs are covered by test cases

### Requirement: XCUITest Critical Flow Tests

The app MUST have XCUITest UI tests covering critical user flows:
- App launch → grid visible
- Add card (URL paste) → card appears in grid → enrichment completes
- Search → results appear → tap card → detail opens
- Archive → restore
- Swipe navigation in serendipity

#### Scenario: Save and enrich flow

- **Given** the app is launched and logged in
- **When** the test taps the FAB, pastes a URL, and saves
- **Then** a card appears in the grid
- **And** the enrichment indicator is visible
- **And** within 10s the card shows tags (on-device enrichment)

### Requirement: Metal Frame Rate Assertions

UI tests MUST assert that Metal rendering maintains target frame rates:
- Grid scroll: 120fps sustained (< 2 dropped frames per second)
- Card entrance stagger: 120fps throughout animation
- Modal spring transition: 120fps

Frame measurement MUST use `XCTMetric` with `XCTClockMetric` and `CADisplayLink` frame drop counting.

#### Scenario: Scroll performance assertion

- **Given** the grid contains 100 cards with images
- **When** the test performs a continuous scroll gesture
- **Then** `CADisplayLink` reports < 2 dropped frames per second
- **And** average frame time is < 8.5ms (120fps budget)

### Requirement: App Launch Time Assertion

The app launch test MUST assert that time from `main()` to first frame rendered is < 500ms. This MUST be measured via `XCTMetric` with `XCTApplicationMetric(.applicationLaunch)`.

#### Scenario: Cold launch under 500ms

- **Given** the app is not in memory
- **When** the test launches the app with performance measurement
- **Then** `XCTApplicationMetric` reports launch duration < 500ms
- **And** the grid skeleton is visible within that time

### Requirement: Search Latency Assertion

Unit tests MUST assert that hybrid search (keyword + vector) completes in < 50ms for a dataset of 10,000 cards with embeddings.

#### Scenario: Search 10k cards under 50ms

- **Given** a test SwiftData container with 10,000 cards and embeddings
- **When** the hybrid search function runs with query "machine learning"
- **Then** results are returned in < 50ms
- **And** the test uses `measure {}` block for statistical significance

### Requirement: Memory Footprint Assertion

Tests MUST assert memory usage stays within bounds:
- Baseline (empty grid): < 80MB
- 100 cards loaded with textures: < 150MB
- 1000 cards (textures for visible only): < 200MB

#### Scenario: Memory under pressure

- **Given** 1000 cards in SwiftData
- **When** the grid is scrolled through all cards
- **Then** peak memory usage stays < 200MB
- **And** texture cache evicts off-screen textures under memory pressure

### Requirement: Core ML Inference Assertion

Unit tests MUST assert that Core ML model inference completes within performance bounds:
- Text classification: < 100ms
- Image classification: < 100ms
- Embedding generation: < 50ms

#### Scenario: Text classification performance

- **Given** a 500-word article content string
- **When** the Core ML text classifier runs in a `measure {}` block
- **Then** average inference time is < 100ms
- **And** the model runs on Neural Engine (verified via `MLComputeUnits`)
