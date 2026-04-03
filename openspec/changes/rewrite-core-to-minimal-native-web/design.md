## Context

Diamond captures URLs, enriches them with AI, and retrieves them through hybrid search. The web implementation requires network for every operation. This rewrite moves the entire loop on-device: SwiftUI for display, Core ML for intelligence, SwiftData for persistence, Metal for rendering, Accelerate for vector math. The Elixir backend becomes an optional sync service.

Target: WWDC Apple Student Developer Scholarship quality — the kind of app that makes reviewers stop and study the code.

```mermaid
flowchart TD
    subgraph Device["iPhone (Everything On-Device)"]
        subgraph UI["SwiftUI + Metal"]
            Share[Share Sheet Extension]
            Grid[Metal Masonry Grid]
            Search[Search Bar]
            Detail[Card Detail View]
        end

        subgraph Intelligence["Core ML + NL"]
            Scraper[URLSession Scraper]
            Classifier[Core ML Classifier]
            Tagger[Core ML Tagger]
            Embedder[NLEmbedding / Core ML]
        end

        subgraph Storage["SwiftData + Accelerate"]
            SD[(SwiftData Store)]
            VectorIdx[vDSP Vector Index]
            Spotlight[Spotlight Index]
        end
    end

    subgraph Cloud["Optional Sync (Elixir)"]
        Sync[OTP Sync Coordinator]
        PG[(PostgreSQL)]
    end

    Share -->|URL| Scraper
    Scraper -->|content| Classifier
    Classifier -->|type + tags| Tagger
    Tagger -->|refined tags| Embedder
    Embedder -->|vector| SD
    SD -->|index| VectorIdx
    SD -->|metadata| Spotlight

    Search -->|query| VectorIdx
    Search -->|query| Spotlight
    VectorIdx -->|ranked cards| Grid
    Grid -->|Metal render| Detail

    SD -.->|opt-in sync| Sync
    Sync -.->|reconcile| PG
    PG -.->|pull changes| SD
```

## Decision 1: SwiftUI + Metal over UIKit or Web

**Chosen**: SwiftUI 6 (iOS 18) with custom Metal shaders for the masonry grid.

**Why SwiftUI over UIKit**: SwiftUI's declarative model aligns with the data flow (SwiftData → View), provides built-in spring animations (`Animation.spring`), and generates less code. The masonry grid is the only component that needs Metal — everything else (modals, search, detail views) uses stock SwiftUI with custom animations.

**Why Metal for the grid**: A masonry layout with 24+ cards, each with images, tags, and animations, requires GPU-composited rendering to hit 120fps on ProMotion displays. UICollectionView with compositional layout gets close but drops frames during spring-physics stagger animations with image decoding. A Metal render pass composites card textures directly, avoiding UIKit's layout engine entirely for the scroll path.

**Metal shader scope** (minimal):
- `CardTileShader.metal` — composites card texture + border + shadow in a single pass
- `SpringPhysics.metal` — compute shader for batch spring position updates (all cards in one dispatch)
- `MasonryLayout.metal` — compute shader for column-packing layout calculation

**Trade-off**: Metal requires manual texture management and isn't SwiftUI-native. We bridge via `MTKView` wrapped in `UIViewRepresentable`. The rest of the app stays pure SwiftUI.

## Decision 2: Core ML On-Device Classification over Cloud APIs

**Chosen**: Core ML models running on Neural Engine for classification, tagging, and embedding.

**Why not cloud APIs**: Privacy is the product. Users save personal bookmarks, notes, creative inspiration — this data defines their creative brain. Sending it to GLM/OpenAI/Gemini servers violates the core promise. On-device inference is also faster (no network latency) and works offline.

**Model architecture**:
- **Classifier**: Fine-tuned MobileNetV3 (image) + DistilBERT (text) for card type classification (10 types). ~15MB combined, runs on Neural Engine in < 100ms.
- **Tagger**: Multi-label classifier trained on the existing tag vocabulary (aesthetic tags, platform tags, content tags). Shares the DistilBERT backbone.
- **Embedder**: Apple's `NLEmbedding` for text similarity (built into iOS, zero download) OR a custom Core ML embedding model (MiniLM-L6, ~22MB) for higher quality. User downloads the model on first launch.

**Fallback chain** (mirrors the web pipeline):
1. Core ML vision model (if image present)
2. Core ML text model (if content available)
3. Rule-based fallback (platform + domain + title keywords)

**Trade-off**: On-device models are smaller and less capable than cloud models (GLM-4, Gemini). Tag quality may be lower. We mitigate by: (a) fine-tuning on the existing enrichment dataset, (b) using the aesthetic vocabulary as a constrained output space, (c) allowing users to edit/add tags.

## Decision 3: SwiftData over Core Data or SQLite

**Chosen**: SwiftData (iOS 17+) for local persistence.

**Why SwiftData over Core Data**: SwiftData is Core Data with Swift-native syntax. Models are `@Model` classes, queries are `@Query` property wrappers, and it integrates directly with SwiftUI views. Less boilerplate, same SQLite backing store, same performance.

**Why not raw SQLite**: SwiftData provides change tracking, lazy loading, batch operations, and CloudKit sync out of the box. Raw SQLite would require reimplementing all of this.

**Schema mapping** (from Prisma → SwiftData):
```swift
@Model
class Card {
    var id: UUID
    var type: CardType  // enum: article, image, note, ...
    var title: String?
    var content: String?
    var url: URL?
    var imageData: Data?  // local image storage
    var embedding: [Float]?  // 384-dim vector (MiniLM-L6)
    var metadata: CardMetadata  // Codable struct
    var tags: [String]
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?  // soft delete
    var archivedAt: Date?
    var processing: Bool
    var enrichmentStage: EnrichmentStage
}

@Model
class Space {
    var id: UUID
    var name: String
    var query: String?
    var isSmart: Bool
    var createdAt: Date
}
```

**Vector storage**: Embeddings stored as `[Float]` array in SwiftData. For search, loaded into memory and searched with `vDSP.distancesSquared` (Accelerate framework). At 10,000 cards × 384 dimensions × 4 bytes = ~15MB in memory — trivial for modern iPhones.

**Trade-off**: SwiftData is newer and has known edge cases with complex queries. We use `@Query` for simple fetches and drop to `ModelContext.fetch(FetchDescriptor)` for complex search.

## Decision 4: Accelerate/vDSP for Vector Search over FAISS or ANNs

**Chosen**: Apple's Accelerate framework (vDSP) for brute-force vector similarity.

**Why brute-force over ANN indexes**: At the expected scale (< 50,000 cards per user), brute-force cosine similarity on 384-dim vectors takes < 5ms on A15 chip using vDSP SIMD operations. ANN indexes (FAISS, HNSW) add complexity and memory overhead for a speedup that doesn't matter at this scale.

**Implementation**:
```swift
// Batch cosine similarity in one vDSP call
let similarities = vDSP.cosineSimilarity(queryVector, cardVectors)
// Top-K selection
let topK = similarities.enumerated().sorted { $0.element > $1.element }.prefix(20)
```

**Hybrid search**: Same scoring weights as the web app:
- Keyword: NSPredicate on title/content/tags + Spotlight ranking
- Semantic: vDSP cosine similarity on embeddings
- Combined: `keyword_score + (semantic_score * 8)`

**Trade-off**: Brute-force doesn't scale to millions of vectors. But a single user won't have millions of cards. If they do, we add an on-device HNSW index later.

## Decision 5: Share Sheet Extension for Capture

**Chosen**: iOS Share Sheet extension for URL capture from any app.

**Why**: The most intuitive way to save content on iOS. User is reading a tweet → taps Share → taps "Save to Brain" → done. No app switching, no copy-paste. The extension runs in-process, writes directly to the shared SwiftData container, and triggers on-device enrichment.

**Extension architecture**:
- `ShareExtension/` target shares the App Group container with the main app
- Extension writes a `Card` to SwiftData with `processing: true`
- Main app's background enrichment pipeline picks it up
- Extension shows a brief confirmation with haptic feedback (`UINotificationFeedbackGenerator.success`)

**Trade-off**: Share extensions have a 120MB memory limit and 30s execution time. Enrichment must happen in the main app, not the extension. The extension only creates the card record.

## Decision 6: Optional Elixir Sync over CloudKit

**Chosen**: Optional Elixir backend for multi-device sync. Not CloudKit.

**Why not CloudKit**: CloudKit syncs data through Apple's servers — the user's bookmarks would be stored in iCloud. For privacy-focused users, this is a non-starter. The Elixir backend can be self-hosted, giving users full control over their sync infrastructure.

**Why keep Elixir**: The existing GenStage pipeline is battle-tested for concurrent operations. Repurposing it for CRDT-based sync (rather than enrichment) leverages its strengths: supervision trees handle network failures, GenStage handles backpressure when syncing large card collections, and the existing PostgreSQL schema stores the canonical state.

**Sync protocol**:
1. Each card has a `lastModifiedAt` timestamp and `deviceId`
2. On sync, device sends cards modified since last sync
3. Elixir merges using last-writer-wins per field
4. Conflicts on tags: union merge (both sides' tags kept)
5. Sync is pull-based (device initiates), never push

**Trade-off**: Users who want sync must run or connect to an Elixir instance. Most users will use the app purely locally. This is intentional — privacy is the default.

## Decision 7: XCTest + Instruments over Playwright

**Chosen**: XCTest for unit tests, XCUITest for UI tests, Instruments for performance profiling.

**Why**: Native testing tools measure what matters — Metal frame times, Neural Engine inference latency, SwiftData query duration, memory pressure. Playwright can't measure any of these.

**Performance assertions**:
- App launch to interactive: < 500ms (measured via `XCTMetric`)
- Grid scroll: 120fps sustained (measured via `CADisplayLink` frame drops)
- Search latency: < 50ms for 10,000 cards (measured via `signpost`)
- Core ML inference: < 100ms per card (measured via `os_signpost`)
- Memory: < 100MB baseline, < 200MB with 1000 cards loaded

## Decision 8: Cognitive Salience Scoring over Chronological Sort

**Chosen**: 4-signal weighted salience score for card ordering.

**Why not chronological**: A chronological feed treats all cards as equally important. But the user's brain doesn't work that way — a card accessed 10 times last week is more cognitively salient than one saved yesterday and never opened. The salience score models the Ebbinghaus forgetting curve (exponential decay for recency) and reinforcement learning (frequency boosts cards the user actually uses).

**Algorithm**: `0.45 * recency + 0.25 * frequency + 0.20 * tagRelevance + 0.10 * clusterCentrality`

- **Recency** (0.45): `exp(-hours/168)` — tau = 1 week. Score is 1.0 at save time, 0.37 at 1 week, 0.05 at 3 weeks.
- **Frequency** (0.25): `log(1 + accessCount) / log(1 + maxAccessCount)` — log-scaled to prevent power-law domination.
- **Tag relevance** (0.20): Overlap between card tags and the user's last 5 search queries. Cards "on the user's mind" surface higher.
- **Cluster centrality** (0.10): Distance to semantic cluster centroid. Central cards are better navigation landmarks.

**Trade-off**: Computing salience for 10,000 cards takes ~2ms. We cache scores and recompute on grid refresh (not per frame).

## Decision 9: CPU Layout + GPU Rendering over Pure GPU

**Chosen**: CPU computes masonry layout (sequential), GPU renders cards (parallel).

**Why not GPU-only layout**: Column-packing is inherently sequential — card N's position depends on column heights after placing cards 0..N-1. GPU compute shaders excel at parallel work, not sequential dependencies. On CPU, placing 200 cards takes 0.08ms. The GPU dispatch overhead alone (encoding + commit + fence) would exceed that. The GPU remains responsible for the parallel work: spring physics simulation, texture compositing, and instanced rendering.

**Trade-off**: "GPU-only" sounds cooler, but would be slower for this algorithm. Engineering is about using the right tool, not the fashionable one.

## Decision 10: K-Means Clustering over DBSCAN for Spatial Proximity

**Chosen**: K-means on card embeddings for gestalt proximity grouping.

**Why not DBSCAN**: K-means gives a fixed number of clusters, which maps cleanly to "column lanes" in the masonry grid. DBSCAN produces variable cluster counts and noise points (unclustered cards), making the layout algorithm harder to reason about. K-means with `k = max(2, cardCount/8)` produces 2-6 clusters for typical collections.

**Implementation**: 10 iterations of k-means with vDSP-accelerated distance computation. < 10ms for 1000 cards with 384-dim embeddings. Runs on a background actor, not the main thread.

**Trade-off**: K-means requires choosing k. Our heuristic (`cardCount/8`) may produce suboptimal clusters for some collections. Users can't see or control clusters directly — they just see related cards near each other.

## Non-Decisions (Preserved Semantics)

- **Card types**: Same 10 types (article, image, note, product, book, video, audio, social, movie, website)
- **Platform detection**: Same 20+ platform routing rules, ported to Swift
- **Tag normalization**: Same stopword lists, aesthetic vocabulary, blocked tags
- **Search scoring**: Same weights (exact_title +10, exact_tag +8, prefix +4, etc.)
- **Enrichment stages**: Same progression (queued → scraping → analyzing → extracting → finalizing → complete)
- **Soft delete pattern**: Same deletedAt/archivedAt semantics
