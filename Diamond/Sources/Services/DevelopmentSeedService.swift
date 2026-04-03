import Foundation
import SwiftData

// MARK: - Development Seed Service

@MainActor
enum DevelopmentSeedService {
    private static let uiTestingArgument = "--ui-testing"
    private static let explicitSeedEnvironmentKey = "DIAMOND_UI_TEST_SEED"

    static func installIfNeeded(modelContext: ModelContext) throws {
        guard shouldSeedSampleContent else { return }

        var cardDescriptor = FetchDescriptor<Card>()
        cardDescriptor.fetchLimit = 1

        if try !modelContext.fetch(cardDescriptor).isEmpty {
            return
        }

        for card in seedCards {
            modelContext.insert(card)
        }

        var spaceDescriptor = FetchDescriptor<Space>()
        spaceDescriptor.fetchLimit = 1

        if try modelContext.fetch(spaceDescriptor).isEmpty {
            modelContext.insert(
                Space(
                    name: "On Device",
                    query: "on-device, core-ml, gemma",
                    isSmart: true
                )
            )
            modelContext.insert(
                Space(
                    name: "Design Systems",
                    query: "swiftui, typography, density",
                    isSmart: true
                )
            )
        }

        try modelContext.save()
    }

    private static var shouldSeedSampleContent: Bool {
        let processInfo = ProcessInfo.processInfo
        return processInfo.arguments.contains(uiTestingArgument)
            || processInfo.environment[explicitSeedEnvironmentKey] == "1"
    }

    private static var seedCards: [Card] {
        let now = Date.now

        return [
            makeCard(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000101")!,
                title: "Designing Local Intelligence",
                content: "A practical blueprint for privacy-first enrichment pipelines, cognitive ranking, and dense SwiftUI retrieval surfaces that still feel human.",
                url: URL(string: "https://example.com/designing-local-intelligence")!,
                tags: ["swiftui", "on-device", "retrieval", "design-systems"],
                summary: "A field guide for shipping local-first intelligence without degrading speed or clarity.",
                imagePath: "bundle://seed-local-intelligence.png",
                galleryPaths: [
                    "bundle://seed-memory-atlas.png",
                    "bundle://seed-quiet-search.png",
                    "bundle://seed-material-grid.png"
                ],
                createdAt: now.addingTimeInterval(-60 * 35),
                accessCount: 6
            ),
            makeCard(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000102")!,
                title: "Gemma on the Plane",
                content: "Notes on running a converted Gemma workflow entirely offline, with strict budgets for memory, tokenizer latency, and simulator-safe fallbacks.",
                url: URL(string: "https://example.com/gemma-on-the-plane")!,
                tags: ["gemma", "on-device", "core-ml", "offline"],
                summary: "What it takes to make a local LLM feel dependable on constrained hardware.",
                imagePath: "bundle://seed-gemma-flight.png",
                createdAt: now.addingTimeInterval(-60 * 140),
                accessCount: 3
            ),
            makeCard(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000103")!,
                title: "Color Systems for Dense Grids",
                content: "A compact note on using restrained accent systems, high-legibility gradients, and stable spatial anchors for content-heavy surfaces.",
                url: URL(string: "https://example.com/color-systems-dense-grids")!,
                tags: ["swiftui", "color", "density", "typography"],
                summary: "How to keep visual density intentional rather than cramped.",
                imagePath: "bundle://seed-color-density.png",
                createdAt: now.addingTimeInterval(-60 * 260),
                accessCount: 1
            ),
            makeCard(
                id: UUID(uuidString: "00000000-0000-0000-0000-000000000104")!,
                title: "Serendipity Without Cloud Search",
                content: "Clustering, salience, and spatial memory can surface the right thing at the right moment without requiring remote APIs or surveillance-heavy ranking.",
                url: URL(string: "https://example.com/serendipity-without-cloud-search")!,
                tags: ["serendipity", "retrieval", "offline", "clustering"],
                summary: "A local-first path to discovery that still feels surprising.",
                imagePath: "bundle://seed-serendipity-map.png",
                createdAt: now.addingTimeInterval(-60 * 420),
                accessCount: 2
            )
        ]
    }

    private static func makeCard(
        id: UUID,
        title: String,
        content: String,
        url: URL,
        tags: [String],
        summary: String,
        imagePath: String? = nil,
        galleryPaths: [String] = [],
        createdAt: Date,
        accessCount: Int
    ) -> Card {
        let canonicalTags = TagSanitizer.normalizeList(tags)
        let embedding = LocalTextEmbeddingGenerator.vector(
            for: [title, content, summary, canonicalTags.joined(separator: " ")].joined(separator: "\n")
        )

        var metadata = CardMetadata()
        metadata.summary = summary
        metadata.scrapedTitle = title
        metadata.scrapedDescription = summary
        metadata.enrichmentSource = "seed"
        metadata.summarySource = "seed"
        metadata.tagsSource = "seed"
        metadata.embeddingProvider = "seed"
        metadata.embeddingModel = "seed"
        metadata.embeddingDimension = embedding.count
        metadata.scrapedImageUrl = imagePath
        metadata.images = galleryPaths.isEmpty ? nil : galleryPaths

        return Card(
            id: id,
            type: .article,
            title: title,
            content: content,
            url: url,
            imagePath: imagePath,
            embedding: embedding,
            tags: canonicalTags,
            metadata: metadata,
            processing: false,
            enrichmentStage: .complete,
            createdAt: createdAt,
            updatedAt: createdAt,
            accessCount: accessCount,
            lastAccessedAt: createdAt.addingTimeInterval(60 * 20)
        )
    }
}
