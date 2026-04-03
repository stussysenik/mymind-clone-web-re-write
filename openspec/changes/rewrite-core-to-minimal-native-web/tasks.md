# Implementation Tasks

Ordered by dependency. Each task is independently verifiable. Tasks within the same phase can be parallelized.

---

## Phase 0: Xcode Project Foundation (blocks everything)

### T01: Create Xcode project with SwiftUI + Metal + SwiftData
- Create iOS app target (iOS 18+, Swift 6)
- Create Share Extension target with shared App Group
- Configure Metal framework and create `.metal` shader files
- Configure SwiftData with shared `ModelContainer`
- Set up folder structure: `Models/`, `Views/`, `Metal/`, `ML/`, `Services/`, `Extensions/`
- **Verify**: Xcode builds, app launches to empty view on simulator, Metal device initializes, SwiftData container creates

### T02: Define SwiftData models (Card, Space) with cognitive fields
- Create `Card` model matching source Prisma schema: id, type, title, content, url, imageData path, embedding `[Float]`, metadata (Codable struct), tags, timestamps, soft delete fields
- Add cognitive layout fields: `spatialHintX: Float?`, `spatialHintY: Float?` (normalized 0-1 position for spatial memory), `accessCount: Int` (detail view open count), `lastAccessedAt: Date?`
- Create `Space` model: id, name, query, isSmart, createdAt
- Create `CardType` enum (10 types), `EnrichmentStage` enum, `CardMetadata` Codable struct, `CardSizeClass` enum (hero/standard), `ScoredCard` struct (cardID, salienceScore, clusterID, sizeClass)
- Create `ModelContainer` configuration shared between main app and Share Extension (App Group)
- **Verify**: Can create, read, update, delete Card and Space in unit test. `@Query` observation fires on insert. Cognitive fields persist across app launches.

### T03: Port platform detection and tag utilities to Swift
- Port `platforms.ts` → `PlatformDetector.swift` (20+ platforms with colors, icons as SF Symbols)
- Port `semantic.ts` → `TagSanitizer.swift` (stopword list, aesthetic vocabulary, blocked tags)
- Port `text-utils.ts` → `TextUtils.swift` (HTML entity decoding, truncation)
- Port card type definitions and enrichment stage enum
- **Verify**: Unit tests pass for all 20+ platform URLs, tag sanitization, and text utilities

### T04d: Build Card Design System (metrics, colors, constants)
- Create `Design/CardMetrics.swift`: all spacing (concentric corner radii: outer 16pt, inner 13pt), platform border 3px, image outline 1px at 10% opacity, gradient scrim parameters, tag pill sizing, typography specs (SF Pro Semibold 15pt for titles)
- Create `Design/TagColors.swift`: port 8-color hash palette from `TagDisplay.tsx:19-28` with exact hex values and djb2 hash function
- Verify platform color hex values match source `platforms.ts` exactly
- **Verify**: Unit test confirms tag hash produces same color for same string. CardMetrics constants compile and are accessible.

---

## Phase 1: Metal Rendering Engine (blocks all UI)

### T04: Build CPU masonry layout with cluster-aware column packing
- Create `Metal/MasonryLayoutEngine.swift`: CPU-side sequential column-packing algorithm
- Cards sorted by cognitive salience score before layout (highest-salience → top-left)
- Cluster-aware column preference: prefer columns whose last card shares the same cluster ID
- Hero card support: 2-column span for hero-sized cards, find best adjacent column pair
- Spatial memory blending: 70% new position + 30% previous spatialHintX/Y
- Miller's law constraint: dynamic card height targeting 6-12 cards per viewport
- Responsive column count: 2 on iPhone portrait, 3 landscape, 4 iPad
- **Verify**: Layout 100 cards in < 0.1ms on CPU. Hero cards span 2 columns. Same-cluster cards appear in adjacent columns. F-pattern: highest-salience card is top-left.

### T04a: Build Text Rasterizer for Metal
- Create `Metal/TextRasterizer.swift`: Core Text-based glyph rasterization into MTLTexture atlas
- Rasterize title text (SF Pro Semibold 15pt, white) and tag text (SF Pro Medium 11pt, colored) for all visible cards
- Glyph atlas management: allocate regions, evict off-screen text, handle Dynamic Type
- **Verify**: Text renders crispy at 3x Retina, atlas fits in 4MB, Dynamic Type changes trigger re-rasterization

### T05: Build Metal card tile render pipeline with content-first design
- Create `CardTileShader.metal` fragment shader with 7-layer compositing:
  1. Card background (white/dark) + 16pt corner radius (SDF rounded rect)
  2. 3px left platform accent border (13pt concentric inner radius)
  3. Full-bleed image (edge-to-edge, no padding, aspect-ratio clamped 1.2-2.0)
  4. Gradient scrim (transparent → 65% black over bottom 45% of image)
  5. Title text overlaid on scrim (sampled from glyph atlas, white, 2 lines max)
  6. Tag pills below image (translucent colored backgrounds from hash palette, max 4)
  7. 1px outline at 10% black opacity (Krehel card definition pattern)
- Instanced rendering: single draw call for all visible cards (24+ instances)
- Texture atlas for card images (MTKTextureLoader, background decoding)
- Placeholder: platform-colored gradient for cards without loaded textures
- **Verify**: Renders 24 content-first card tiles in 1 draw call, frame time < 4ms, title readable over any image via gradient scrim

### T06: Build GPU spring physics compute shader
- Create `SpringPhysics.metal` compute shader: evaluates spring differential equation per card
- Parameters: mass, stiffness, damping (mapped from SwiftUI `.spring(response:dampingFraction:)`)
- Per-card state: position, velocity, target, startTime (for stagger)
- Swift-side `SpringAnimator` class manages compute buffers and animation lifecycle
- **Verify**: 24-card staggered entrance animates at 120fps on device, spring settles without oscillation

### T07: Build MTKView + UIViewRepresentable bridge with cognitive constraints
- Create `MetalGridView` (MTKView subclass) with `CADisplayLink` for ProMotion
- Create `MetalGridRepresentable` (UIViewRepresentable) for SwiftUI integration
- Miller's law viewport constraint: dynamic card height calculation targeting 6-12 cards visible per viewport
- Spatial memory persistence: save normalized positions to SwiftData on layout completion
- Handle scroll via `UIPanGestureRecognizer` → update viewport offset in Metal
- Handle tap via `UITapGestureRecognizer` → hit-test card positions → report to SwiftUI
- Adaptive frame rate: 120fps during interaction, minimum during idle
- **Verify**: Grid scrolls smoothly, tap selects correct card, 6-12 cards visible per viewport, spatial hints persist across app restarts

---

## Phase 2: On-Device Intelligence (can parallel with Phase 1)

### T08: Implement URL scraper with platform-specific extraction
- `URLScraper.swift`: fetch HTML via URLSession, parse with SwiftSoup
- Platform-specific extractors: YouTube oEmbed, Twitter meta tags, Instagram OG, Reddit, Wikipedia, etc.
- Extract: title, description, og:image URL, author, published date, engagement metrics
- Download og:image → HEIC compress → store in app container
- 10s timeout, graceful failure with partial metadata
- **Verify**: Scrapes a YouTube, Twitter, and article URL correctly. Fails gracefully when offline.

### T09: Integrate Core ML classification models
- Create `OnDeviceClassifier.swift` with fallback chain:
  1. Core ML vision model (if image present, ~7MB download)
  2. Core ML text model (if content available, ~8MB download)
  3. Rule-based fallback (platform + domain + title keywords, ships built-in)
- Model download manager with progress, resume support, Settings toggle
- Output: card type + tags constrained to aesthetic vocabulary
- **Verify**: Classifies an article URL and image correctly. Rule-based works without model download. Inference < 100ms.

### T10: Implement on-device embedding generation
- `EmbeddingService.swift` with two backends:
  1. `NLEmbedding.wordEmbedding(for: .english)` — built-in, 512-dim, zero download
  2. Core ML MiniLM-L6 model — 384-dim, ~22MB download, higher quality
- Sentence embedding via word vector averaging (NLEmbedding) or direct model inference (Core ML)
- Store `[Float]` array in SwiftData Card model
- **Verify**: Generates embedding for text, stores in SwiftData, cosine similarity between related texts > 0.7

### T04b: Build Cognitive Salience Engine
- Create `Services/CognitiveSalienceEngine.swift`: compute 4-signal salience score for all cards
- Recency (0.45): exponential decay `exp(-hours/168)` (tau = 1 week)
- Access frequency (0.25): `log(1 + accessCount) / log(1 + maxAccessCount)`
- Tag relevance (0.20): overlap with last 5 search query tags (stored in UserDefaults)
- Cluster centrality (0.10): distance to semantic cluster centroid (from SemanticClusterer)
- Compute `SalienceContext` with recent search tags and max access count
- Determine hero/standard sizing per card (bento rules: most recent, top-2 with image, 5+ accesses)
- **Verify**: Scores compute in < 2ms for 1000 cards. Most recent card always ranks highest. Card accessed 10x ranks higher than card accessed 1x with same recency.

### T04c: Build Semantic Clusterer
- Create `Services/SemanticClusterer.swift`: k-means clustering on card embeddings
- k = max(2, cardCount/8), 10 iterations, k-means++ initialization
- vDSP-accelerated distance computation
- Compute cluster centrality (distance to centroid) for salience scoring
- Run on background actor, not main thread
- Cards without embeddings assigned to cluster -1 (no preference in layout)
- **Verify**: 1000 cards with 384-dim embeddings cluster in < 10ms. Cards about similar topics end up in same cluster.

### T11: Build background enrichment pipeline
- `EnrichmentPipeline.swift` using Swift structured concurrency
- Pipeline: scrape → classify → tag → embed → store
- Max 3 concurrent enrichments (Neural Engine + URLSession)
- Update `enrichmentStage` at each transition (SwiftData observation drives UI)
- Fallback guarantee: always produce at least 2 tags
- **Verify**: Save a URL, observe stage transitions in debugger, final card has title + tags + embedding
  Status: partially implemented in the package as a local scrape → tag → embed coordinator with Apple Natural Language embeddings and Core ML / Gemma-ready backend resolution; model-specific classifiers still need concrete `.mlmodel` assets.

---

## Phase 3: SwiftUI Views (blocks on Phase 1 + Phase 2)

### T12: Build main tab navigation and layout
- `ContentView` with `TabView`: Home, Spaces, Serendipity, Graph, Settings
- Floating Action Button overlay for card capture
- iPhone-optimized layout (no iPad-specific code yet)
- **Verify**: All tabs navigate, FAB is visible and tappable on all tabs

### T13: Build home view with cognitive Metal grid
- `HomeView` with `MetalGridRepresentable` displaying cards via `@Query`
- Wire `CognitiveSalienceEngine` to compute salience scores on grid refresh
- Wire `SemanticClusterer` to assign cluster IDs for spatial proximity
- Feed salience-sorted + cluster-annotated cards to `MasonryLayoutEngine`
- Search bar at top (SwiftUI `TextField` with serif italic styling)
- Pull-to-refresh triggers salience recalculation
- Card tap → navigate to Card Detail (increments accessCount)
- **Verify**: Grid shows cards in salience order (most recent/accessed top-left). Related cards cluster spatially. Hero cards span 2 columns. 6-12 cards visible per viewport.
  Status: partially implemented as a SwiftUI masonry feed with salience ranking, semantic clustering, card-detail navigation, bundled review imagery, and scraped preview-image support; the Metal-backed renderer and pull-to-refresh affordance are still pending.

### T14: Build Add sheet with capture flow
- `AddSheetView`: URL paste, note text, image picker
- Auto-detect mode (link vs note vs image)
- Batch URL support
- Spring animation open/close
- Haptic feedback on save
- Wire to `EnrichmentPipeline`
- **Verify**: Can save URL, note, batch URLs, and images. Haptic fires. Card appears in grid.

### T15: Build Share Sheet extension
- Share Extension target with minimal UI (app icon + "Saving..." text)
- Write Card to shared SwiftData container
- Haptic confirmation
- Dismiss within 300ms
- **Verify**: Can share a URL from Safari to the extension, card appears in main app

### T16: Build Card Detail view with engagement tracking
- Full-screen detail with image, title, content, tags, metadata
- On open: increment `card.accessCount`, set `card.lastAccessedAt = Date.now` (feeds salience scoring)
- Editable title and tags (inline editing)
- Re-enrich button (re-runs pipeline)
- Similar cards section (powered by on-device search)
- Shared element transition from grid (using `.matchedGeometryEffect` or Metal Flip)
- **Verify**: Detail opens with smooth transition, edits save, re-enrich triggers pipeline, accessCount increments on each open
  Status: partially implemented with native detail navigation, inline title/tag editing, access tracking, re-enrich queueing, and heuristic related-card ranking; shared-element motion and full vector-search-backed retrieval are still pending.

### T17: Build AnalyzingIndicator
- Processing indicator with rotating gradient ring (SwiftUI `AngularGradient` + `rotationEffect`)
- Stage icons with crossfade animation
- Progress dots per stage
- Driven by SwiftData `enrichmentStage` observation
- **Verify**: Indicator shows during enrichment, stages animate in sequence, disappears on complete

### T18: Build search results view with salience feedback
- `SearchView` with hybrid search integration
- Debounced input (350ms)
- Results displayed in Metal grid
- Mode indicator (keyword / semantic-hybrid)
- Tag and type filter chips
- Persist search query tags to UserDefaults (last 5 queries, used by salience engine for tag relevance signal)
- **Verify**: Search returns ranked results in < 50ms, filters work, semantic indicator appears, recent search tags persist for salience scoring

---

## Phase 4: Secondary Views (can parallel within phase)

### T19: Build Spaces view
- Space list with card counts
- Create space modal
- Space detail: filtered card grid
- Smart space suggestions (tag frequency analysis via SwiftData aggregate)
- **Verify**: Spaces list loads, filtering works, suggestions appear

### T20: Build Serendipity view
- Single-card focus carousel
- Swipe gesture with Metal spring physics (velocity-proportional momentum)
- Keyboard/button navigation
- Shuffle button
- **Verify**: Random cards load, swipe navigates with spring physics, shuffle randomizes

### T21: Build Archive and Trash views
- Archive view: `@Query` with `archivedAt != nil` predicate
- Trash view: `@Query` with `deletedAt != nil` predicate
- Bulk actions: empty trash, restore all
- Swipe-to-archive, swipe-to-delete gestures
- **Verify**: Cards appear in correct views, bulk actions work, swipe gestures function

### T22: Build Settings view
- Model download management (status, download, delete)
- Optional Elixir sync configuration (server URL, auth)
- Theme (automatic, uses system appearance)
- About / version
- **Verify**: Model downloads work, sync toggle persists, settings save

### T23: Build Graph view
- Force-directed graph using SpriteKit or SceneKit (not Metal — complexity not justified here)
- Nodes = cards (colored by type), edges = shared tags
- Tap node → card detail
- **Verify**: Graph renders with correct connections, tap navigates to detail

---

## Phase 5: On-Device Search Infrastructure

### T24: Implement vDSP vector search
- `VectorSearchEngine.swift`: load all embeddings into memory, batch cosine similarity via `vDSP`
- Top-K selection with threshold
- Memory-mapped for large collections
- **Verify**: Cosine similarity for 10,000 × 384-dim vectors completes in < 50ms

### T25: Implement hybrid search blending
- Combine keyword scores (NSPredicate-based) with semantic scores (vDSP)
- Same formula: `keyword_score + semantic_score * 8`
- Deduplication and final ranking
- **Verify**: Hybrid search returns correctly ranked results matching source behavior

### T26: Implement Spotlight indexing
- Index all cards in `CSSearchableIndex`
- Update index on card create/update/delete
- Handle Spotlight tap → deep link to card detail
- **Verify**: Card appears in iOS Spotlight search, tap opens app to correct card

---

## Phase 6: Testing

### T27: Write XCTest unit tests
- Platform detection (20+ URLs)
- Tag sanitization (stopwords, blocked, aesthetic vocabulary)
- Search scoring (keyword weights, hybrid blending)
- Vector operations (cosine similarity, Jaccard)
- SwiftData CRUD operations
- **Verify**: All unit tests pass, > 80% coverage on core logic

### T28: Write XCUITest critical flow tests
- Launch → grid visible
- Save URL → card appears → enrichment completes
- Search → results → detail
- Archive → restore
- Share extension (if testable)
- **Verify**: All UI tests pass on iPhone 15 Pro simulator

### T29: Add performance assertions
- App launch < 500ms (`XCTApplicationMetric`)
- Grid scroll 120fps (frame drop counting)
- Search < 50ms for 10k cards (`measure {}`)
- Core ML inference < 100ms (`measure {}`)
- Memory < 200MB with 1000 cards
- **Verify**: All performance assertions pass on target device

---

## Phase 7: Polish & Ship

### T30: Implement optional Elixir sync service
- `SyncService.swift`: REST client for Elixir backend
- Pull-based sync (device initiates)
- Last-writer-wins per field, union merge for tags
- Background sync every 5 minutes when enabled
- **Verify**: Cards sync between two devices via Elixir backend

### T31: App Store preparation
- App icon (SF Symbol-based or custom)
- Launch screen (minimal, instant)
- Privacy policy (local-first, no data collection)
- App Store screenshots (iPhone 15 Pro, iPhone SE)
- **Verify**: Archive builds, no warnings, passes App Store validation

### T32: WWDC scholarship quality polish + exemplary tutorial documentation
- Instruments profiling pass: eliminate all frame drops, reduce memory pressure
- Accessibility audit: VoiceOver support, Dynamic Type, reduce motion
- Haptic feedback audit: appropriate feedback on all interactions (success, selection, impact)
- Animation polish: every transition uses spring physics, no linear easing anywhere
- Full educational documentation pass using the comment system:
  - `// MARK: - [Section] — [one-sentence teaching point]` on every logical section
  - `// WHY-NOT-JUST [obvious approach]? [reason]` on every non-obvious engineering decision
  - `// PERF: [measurement] on [hardware]. Breakeven at [scale].` on performance-critical code
  - `// MEM: [what prevents leak]. Without this, [consequence].` on memory management
  - `// THREAD: [why this annotation]. Swift 6 enforces [rule].` on concurrency boundaries
- File-level doc comments: purpose, what it teaches, performance characteristics, references
- **Verify**: Instruments shows zero dropped frames, VoiceOver navigates all views, a junior developer can understand every engineering decision from comments alone
