# on-device-search

Hybrid retrieval combining on-device vector similarity (Accelerate/vDSP) with full-text matching (NSPredicate), all computed locally in < 50ms.

## ADDED Requirements

### Requirement: Keyword Search with Ranked Scoring

The app MUST support keyword search with weighted scoring matching the source system:
- Exact title match: +10 points
- Exact tag match: +8 points
- Title prefix match: +4 points
- Title contains match: +2 points
- Content contains match: +1 point

Search MUST use SwiftData `FetchDescriptor` with `NSPredicate` for database-level filtering.

#### Scenario: Keyword search ranks correctly

- **Given** cards titled "SwiftUI Animations" and "Swift Package Manager"
- **When** the user searches "SwiftUI"
- **Then** "SwiftUI Animations" scores higher (exact title prefix +4) than "Swift Package Manager" (partial match +2)
- **And** results return in < 10ms for 10,000 cards

### Requirement: On-Device Vector Similarity Search

The app MUST support semantic search using Accelerate framework's vDSP operations:
1. Generate query embedding using the same model as card embeddings (NLEmbedding or Core ML)
2. Compute cosine similarity against all card embeddings using `vDSP.cosineSimilarity`
3. Return top-K results ranked by similarity

All computation MUST happen on-device with zero network calls.

#### Scenario: Semantic search finds related cards

- **Given** a card about "neural network training" with embedding
- **When** the user searches "machine learning optimization"
- **Then** the query is embedded on-device
- **And** vDSP computes cosine similarity against all card vectors
- **And** "neural network training" appears in top results
- **And** total search latency is < 50ms for 10,000 cards

### Requirement: Hybrid Score Blending

The app MUST blend keyword and semantic scores using the same formula as the source: `final_score = keyword_score + (semantic_score * 8)`. Results MUST be deduplicated and sorted by final score.

#### Scenario: Hybrid search combines both signals

- **Given** a card matches both keyword ("react") and semantic similarity
- **When** hybrid scoring runs
- **Then** the card's final score combines both: `keyword_score + semantic_score * 8`
- **And** it ranks higher than cards matching only one signal

### Requirement: Tag and Type Filtering

The app MUST support filtering search results by tag (case-insensitive array contains) and card type. Filters MUST combine with search query via AND logic.

#### Scenario: Filter by tag during search

- **Given** the user searches "design" with tag filter "typography"
- **Then** only cards matching "design" AND containing "typography" tag are returned

### Requirement: Similar Cards

The app MUST support finding similar cards using the same hybrid similarity as the source:
- Embedding + tags: `0.6 * cosine_sim + 0.4 * jaccard_similarity`
- Embedding only: pure cosine distance
- Tags only: pure Jaccard similarity

The source card MUST be excluded from results.

#### Scenario: Similar cards for enriched card

- **Given** a card with embedding and tags `['swift', 'animation', 'ios']`
- **When** the user requests similar cards
- **Then** results are ranked by `0.6 * vDSP_cosine + 0.4 * tag_jaccard`
- **And** top 6 results are returned
- **And** computation completes in < 20ms

### Requirement: Spotlight Integration

The app MUST index all cards in Spotlight (`CSSearchableIndex`) so users can find cards from the iOS home screen search. Spotlight items MUST include: title, tags (as keywords), card type, and thumbnail.

#### Scenario: Find card from iOS home screen

- **Given** a card titled "SwiftUI Navigation Patterns" is indexed in Spotlight
- **When** the user searches "SwiftUI Navigation" from the iOS home screen
- **Then** the card appears in Spotlight results with title and thumbnail
- **And** tapping the result opens the card in the app

### Requirement: Random Card Discovery

The app MUST support fetching N random cards for the serendipity feature using `FetchDescriptor` with random offset. Results MUST exclude soft-deleted and archived cards.

#### Scenario: Serendipity loads random cards

- **Given** the user navigates to the Serendipity view
- **When** the view loads
- **Then** 5-100 random cards are fetched from SwiftData
- **And** cards are presented in a single-focus carousel
