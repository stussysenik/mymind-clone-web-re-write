/// Card.swift
///
/// The core data model for saved content. Each Card represents a URL, note,
/// or image that the user has captured into their "creative brain."
///
/// TEACHES: SwiftData @Model with complex types (enums, Codable structs,
///          Float arrays for embeddings), soft delete patterns, and cognitive
///          layout metadata for neuroscience-informed grid ordering.
///
/// PERFORMANCE: SwiftData stores embeddings as [Float] blobs in SQLite.
/// At 10,000 cards x 384 dims x 4 bytes = ~15MB. Loaded into memory for
/// vDSP vector search — trivial for modern iPhones (6GB+ RAM).

import Foundation
import SwiftData
import SwiftUI

// MARK: - Card Model — the atomic unit of the creative brain

@Model
final class Card {

    // MARK: - Identity
    var id: UUID
    var type: String  // CardType raw value (article, image, note, etc.)

    // MARK: - Content
    var title: String?
    var content: String?
    var url: URL?
    var imagePath: String?  // Relative path in app container (not SwiftData blob)

    // MARK: - Intelligence
    /// Text embedding vector for semantic search.
    /// Dimensions: 384 (MiniLM-L6) or 512 (NLEmbedding).
    /// Stored as SQLite blob, loaded into memory for vDSP cosine similarity.
    var embedding: [Float]?
    var tags: [String]

    // MARK: - Enrichment State
    /// Structured metadata from the enrichment pipeline.
    /// WHY-NOT-JUST use individual fields?
    /// The enrichment pipeline produces varied metadata per platform
    /// (Twitter has engagement metrics, YouTube has duration, etc.).
    /// A Codable struct with optional fields handles this heterogeneity
    /// without schema migrations when new platforms are added.
    var metadata: CardMetadata
    var processing: Bool
    var enrichmentStage: String  // EnrichmentStage raw value

    // MARK: - Timestamps
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?    // Soft delete — nil means active
    var archivedAt: Date?   // Archive flag — nil means not archived

    // MARK: - Cognitive Layout Metadata
    /// Normalized (0-1) grid position for spatial memory preservation.
    /// WHY store position? Humans build spatial memory of where things are.
    /// By persisting positions and blending with new salience-based positions
    /// (70% new + 30% old), cards stay "near" where users remember them.
    var spatialHintX: Float?
    var spatialHintY: Float?

    /// Number of times the user opened the detail view for this card.
    /// Feeds into the cognitive salience score (access frequency signal).
    var accessCount: Int

    /// Last time the user interacted with this card (viewed detail, edited).
    /// Used for time-windowed frequency calculations.
    var lastAccessedAt: Date?

    // MARK: - Initializer

    init(
        id: UUID = UUID(),
        type: CardType = .article,
        title: String? = nil,
        content: String? = nil,
        url: URL? = nil,
        imagePath: String? = nil,
        embedding: [Float]? = nil,
        tags: [String] = [],
        metadata: CardMetadata = CardMetadata(),
        processing: Bool = false,
        enrichmentStage: EnrichmentStage = .queued,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        deletedAt: Date? = nil,
        archivedAt: Date? = nil,
        spatialHintX: Float? = nil,
        spatialHintY: Float? = nil,
        accessCount: Int = 0,
        lastAccessedAt: Date? = nil
    ) {
        self.id = id
        self.type = type.rawValue
        self.title = title
        self.content = content
        self.url = url
        self.imagePath = imagePath
        self.embedding = embedding
        self.tags = tags
        self.metadata = metadata
        self.processing = processing
        self.enrichmentStage = enrichmentStage.rawValue
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
        self.archivedAt = archivedAt
        self.spatialHintX = spatialHintX
        self.spatialHintY = spatialHintY
        self.accessCount = accessCount
        self.lastAccessedAt = lastAccessedAt
    }
}

// MARK: - Computed Properties — type-safe accessors for raw string fields

extension Card {
    /// Type-safe card type accessor
    var cardType: CardType {
        get { CardType(rawValue: type) ?? .article }
        set { type = newValue.rawValue }
    }

    /// Type-safe enrichment stage accessor
    var stage: EnrichmentStage {
        get { EnrichmentStage(rawValue: enrichmentStage) ?? .queued }
        set { enrichmentStage = newValue.rawValue }
    }

    /// Platform detected from the URL
    var platform: Platform {
        guard let url else { return .unknown }
        return PlatformDetector.detect(from: url)
    }

    /// Platform accent color for the 3px left border
    var platformColor: Color {
        platform.color
    }

    /// Whether this card is active (not deleted or archived)
    var isActive: Bool {
        deletedAt == nil && archivedAt == nil
    }
}

// MARK: - Card Type — the 10 content categories

enum CardType: String, Codable, CaseIterable, Sendable {
    case article
    case image
    case note
    case product
    case book
    case video
    case audio
    case social
    case movie
    case website
}

// MARK: - Enrichment Stage — pipeline progression

enum EnrichmentStage: String, Codable, CaseIterable, Sendable {
    case queued
    case scraping
    case analyzing
    case extracting
    case finalizing
    case complete
}

// MARK: - Card Metadata — flexible enrichment output

/// Codable struct for heterogeneous enrichment metadata.
/// WHY-NOT-JUST use a dictionary?
/// Codable structs provide compile-time type safety and IDE autocompletion.
/// Optional fields handle platform-specific data without runtime type checking.
struct CardMetadata: Codable, Sendable {
    // Enrichment provenance
    var enrichmentSource: String?      // "coreml", "rule-based", "fallback"
    var tagsSource: String?
    var summarySource: String?
    var titleSource: String?
    var enrichmentError: String?
    var enrichmentFailedAt: Date?

    // Enrichment timing
    var scrapeMs: Int?
    var classifyMs: Int?
    var embedMs: Int?
    var totalMs: Int?

    // Scraped content
    var scrapedTitle: String?
    var scrapedDescription: String?
    var scrapedImageUrl: String?
    var summary: String?

    // Social metadata
    var platform: String?
    var author: String?
    var authorHandle: String?
    var authorName: String?
    var publishedAt: Date?

    // Media
    var images: [String]?
    var hashtags: [String]?
    var mentions: [String]?

    // Engagement metrics (social platforms)
    var likes: Int?
    var retweets: Int?
    var replies: Int?
    var views: Int?

    // Embedding provenance
    var embeddingProvider: String?      // "nlembedding", "coreml-minilm"
    var embeddingModel: String?
    var embeddingDimension: Int?

    init() {}
}

// MARK: - Card Size Class — bento grid hero vs standard

/// Determines whether a card spans 1 or 2 columns in the masonry grid.
/// Hero cards (2x) are reserved for the most cognitively salient content:
/// most recently saved, frequently accessed, or highly relevant to recent searches.
enum CardSizeClass: Int, Sendable {
    case standard = 1   // 1 column width
    case hero = 2       // 2 column span (bento grid highlight)
}

// MARK: - Scored Card — layout engine input

/// Intermediate representation for the masonry layout engine.
/// Cards are scored by CognitiveSalienceEngine, assigned clusters by
/// SemanticClusterer, and sized by bento grid rules before being passed
/// to the MasonryLayoutEngine for position computation.
struct ScoredCard: Sendable {
    let cardID: UUID
    let salienceScore: Float    // 0.0 ... 1.0, drives position priority
    let clusterID: Int          // Semantic cluster assignment (-1 = no cluster)
    let sizeClass: CardSizeClass
    let contentHeight: Float    // Estimated card height in points
}
