# on-device-enrichment

Core ML classification pipeline running on Neural Engine — scrape, classify, tag, embed, fully offline. Zero cloud dependency.

## ADDED Requirements

### Requirement: On-Device URL Scraping

The app MUST scrape URL content using `URLSession` + `SwiftSoup` (HTML parsing) without any server intermediary. Platform-specific extraction rules MUST be ported from the source project's scraper (YouTube oEmbed, Twitter metadata, Instagram Open Graph, etc.).

#### Scenario: Scrape article URL

- **Given** a Card with `url: 'https://example.com/article'` and `enrichmentStage: .scraping`
- **When** the scraper runs
- **Then** `URLSession` fetches the HTML
- **And** SwiftSoup extracts: title, description, og:image, author, published date
- **And** the Card is updated with scraped metadata
- **And** `enrichmentStage` advances to `.analyzing`

#### Scenario: Scrape fails gracefully

- **Given** the URL is unreachable (airplane mode, 404, timeout)
- **When** the scraper fails after 10s timeout
- **Then** the pipeline continues with whatever metadata is available (URL domain, platform detection)
- **And** fallback tags are generated from URL structure
- **And** the card is never stuck in a failed state

### Requirement: Core ML Classification

The app MUST classify cards using on-device Core ML models running on Neural Engine:
- **Vision model**: MobileNetV3-based image classifier for cards with images
- **Text model**: DistilBERT-based text classifier for content/title
- Output: card type (10 types) + confidence score

Inference MUST complete in < 100ms per card on A15 chip or newer.

#### Scenario: Image card classification

- **Given** a Card with an image (screenshot of a design)
- **When** the vision Core ML model runs
- **Then** it classifies the card as `type: .image` with tags like `['design', 'ui', 'minimalist']`
- **And** inference completes in < 100ms on Neural Engine
- **And** no network request is made

#### Scenario: Text card classification

- **Given** a Card with scraped article content about machine learning
- **When** the text Core ML model runs
- **Then** it classifies as `type: .article` with tags like `['machine-learning', 'ai', 'research']`
- **And** the model uses the constrained aesthetic vocabulary from the source project

### Requirement: On-Device Tag Generation

The app MUST generate tags using the Core ML classifier output constrained to the source project's tag vocabulary (aesthetic tags, content tags, platform tags). Tags MUST be sanitized using the same stopword list and blocked tag rules.

#### Scenario: Tags match source vocabulary

- **Given** the Core ML model outputs raw predictions
- **When** the tag generation pipeline runs
- **Then** tags are mapped to the canonical vocabulary (e.g., `minimalist`, `typography`, `brutalist`)
- **And** blocked tags are filtered (`ai`, `amazing`, `clean`, etc.)
- **And** platform-noise tags are stripped (`twitter`, `instagram` as tags)
- **And** the card receives 3-8 relevant tags

### Requirement: On-Device Embedding Generation

The app MUST generate text embeddings using either Apple's built-in `NLEmbedding` (zero download, 512-dim) or a downloaded Core ML model (MiniLM-L6, 384-dim, ~22MB). The user MUST be able to download the higher-quality model on first launch.

#### Scenario: Embedding with built-in NLEmbedding

- **Given** the user has not downloaded the custom model
- **When** a card is enriched
- **Then** `NLEmbedding.wordEmbedding(for: .english)` generates a sentence vector
- **And** the 512-dim vector is stored in SwiftData
- **And** no download or network request occurs

#### Scenario: Embedding with downloaded Core ML model

- **Given** the user has downloaded the MiniLM-L6 model
- **When** a card is enriched
- **Then** the Core ML model generates a 384-dim embedding on Neural Engine
- **And** inference completes in < 50ms
- **And** the embedding is stored in SwiftData

### Requirement: Background Enrichment Pipeline

The app MUST run enrichment as a background task using Swift structured concurrency (`Task`, `TaskGroup`). Each card enriches independently. The pipeline MUST update `enrichmentStage` at each transition so the UI can animate progress. Pipeline stages: `queued → scraping → analyzing → extracting → finalizing → complete`.

#### Scenario: Pipeline processes 5 cards concurrently

- **Given** 5 cards are saved via batch capture
- **When** the enrichment pipeline runs
- **Then** up to 3 cards enrich concurrently (Neural Engine + URLSession parallelism)
- **And** each card's `enrichmentStage` updates trigger SwiftData observation
- **And** the Metal grid animates stage transitions for each card independently

### Requirement: Fallback Tag Guarantee

If all Core ML models fail (corrupted model, unsupported device), the app MUST generate at least 2 tags from: URL domain, platform name, content keywords, and card type. Cards MUST never remain tagless.

#### Scenario: Model inference fails

- **Given** the Core ML model throws an error
- **When** the fallback handler runs
- **Then** tags are generated from URL parsing (e.g., `['github', 'repository']` for a GitHub URL)
- **And** `metadata.enrichmentSource` is set to `.fallback`
- **And** `processing` is set to `false`

### Requirement: Model Download and Management

The app MUST ship with a minimal rule-based classifier (< 1MB) and offer optional Core ML model downloads:
- Text classifier: ~8MB
- Vision classifier: ~7MB
- Embedding model (MiniLM-L6): ~22MB

Downloads MUST show progress, support resume-after-interrupt, and store models in the app container.

#### Scenario: First launch model download

- **Given** the user launches the app for the first time
- **When** the onboarding flow presents
- **Then** it offers to download ML models with size information
- **And** the user can skip and use rule-based classification
- **And** models can be downloaded later from Settings
