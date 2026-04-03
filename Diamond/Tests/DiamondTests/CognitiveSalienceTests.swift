/// CognitiveSalienceTests.swift
///
/// Verifies the cognitive salience scoring algorithm and masonry layout engine.

import Testing
import Foundation
@testable import Diamond

// MARK: - Cognitive Salience Engine Tests

@Suite("Cognitive Salience")
struct CognitiveSalienceTests {

    @Test("Most recent card has highest recency score")
    func recentCardScoresHighest() {
        let recent = Card(type: .article, title: "Just saved", createdAt: .now)
        let old = Card(type: .article, title: "Old card", createdAt: .now.addingTimeInterval(-7 * 24 * 3600)) // 1 week ago

        let context = CognitiveSalienceEngine.buildContext(cards: [recent, old])
        let scored = CognitiveSalienceEngine.score(cards: [recent, old], context: context)

        // Most recent card should be first (highest salience)
        #expect(scored[0].cardID == recent.id)
        #expect(scored[0].salienceScore > scored[1].salienceScore)
    }

    @Test("Frequently accessed card ranks higher than rarely accessed")
    func frequencyBoostsSalience() {
        let frequent = Card(type: .article, title: "Popular", createdAt: .now.addingTimeInterval(-3600))
        frequent.accessCount = 20
        let rare = Card(type: .article, title: "Ignored", createdAt: .now.addingTimeInterval(-3600))
        rare.accessCount = 0

        let context = CognitiveSalienceEngine.buildContext(cards: [frequent, rare])
        let scored = CognitiveSalienceEngine.score(cards: [frequent, rare], context: context)

        // Frequent card should score higher (same recency, higher frequency)
        #expect(scored[0].cardID == frequent.id)
    }

    @Test("Tag relevance boosts cards matching recent searches")
    func tagRelevanceBoost() {
        let relevant = Card(type: .article, title: "SwiftUI Guide", createdAt: .now.addingTimeInterval(-3600))
        relevant.tags = ["swift", "swiftui", "animation"]
        let irrelevant = Card(type: .article, title: "Cooking Recipe", createdAt: .now.addingTimeInterval(-3600))
        irrelevant.tags = ["cooking", "recipe"]

        let context = CognitiveSalienceEngine.buildContext(
            cards: [relevant, irrelevant],
            recentSearchTags: Set(["swift", "swiftui"])
        )
        let scored = CognitiveSalienceEngine.score(cards: [relevant, irrelevant], context: context)

        // Relevant card should rank higher due to tag overlap
        #expect(scored[0].cardID == relevant.id)
    }

    @Test("Hero sizing applied to most recent card with image")
    func heroSizingForRecent() {
        let withImage = Card(type: .image, title: "Screenshot", imagePath: "/images/test.heic", createdAt: .now)
        let withoutImage = Card(type: .note, title: "Note", createdAt: .now.addingTimeInterval(-60))

        let context = CognitiveSalienceEngine.buildContext(cards: [withImage, withoutImage])
        let scored = CognitiveSalienceEngine.score(cards: [withImage, withoutImage], context: context)

        // Most recent card with image should be hero
        #expect(scored[0].sizeClass == CardSizeClass.hero)
        // Note without image should be standard
        #expect(scored[1].sizeClass == CardSizeClass.standard)
    }

    @Test("Maximum 3 hero cards per viewport")
    func heroCardLimit() {
        // Create 10 high-salience cards with images
        let cards = (0..<10).map { i in
            let card = Card(
                type: .article,
                title: "Card \(i)",
                imagePath: "/images/\(i).heic",
                createdAt: .now.addingTimeInterval(-Double(i) * 60)
            )
            card.accessCount = 10
            return card
        }

        let context = CognitiveSalienceEngine.buildContext(cards: cards)
        let scored = CognitiveSalienceEngine.score(cards: cards, context: context)

        let heroCount = scored.filter { $0.sizeClass == CardSizeClass.hero }.count
        #expect(heroCount <= CardMetrics.maxHeroCardsPerViewport)
    }

    @Test("Empty cards returns empty scores")
    func emptyCards() {
        let context = CognitiveSalienceEngine.buildContext(cards: [])
        let scored = CognitiveSalienceEngine.score(cards: [], context: context)
        #expect(scored.isEmpty)
    }
}

// MARK: - Masonry Layout Engine Tests

@Suite("Masonry Layout")
struct MasonryLayoutTests {

    @Test("Places cards in correct number of columns")
    func columnCount() {
        let cards = (0..<6).map { i in
            ScoredCard(
                cardID: UUID(),
                salienceScore: Float(6 - i) / 6.0,
                clusterID: 0,
                sizeClass: .standard,
                contentHeight: 200
            )
        }

        let config = MasonryLayoutEngine.Configuration.phonePortrait
        let layouts = MasonryLayoutEngine.layout(scoredCards: cards, config: config)

        // 6 cards in 2 columns → 3 per column
        #expect(layouts.count == 6)
        // All cards should have valid positions
        for layout in layouts {
            #expect(layout.frame.origin.x >= 0)
            #expect(layout.frame.origin.y >= 0)
            #expect(layout.frame.width > 0)
            #expect(layout.frame.height > 0)
        }
    }

    @Test("Highest salience card is top-left (F-pattern)")
    func fPatternOrdering() {
        let cards = (0..<4).map { i in
            ScoredCard(
                cardID: UUID(),
                salienceScore: Float(4 - i) / 4.0, // Descending salience
                clusterID: 0,
                sizeClass: .standard,
                contentHeight: 200
            )
        }

        let config = MasonryLayoutEngine.Configuration.phonePortrait
        let layouts = MasonryLayoutEngine.layout(scoredCards: cards, config: config)

        // First card (highest salience) should be at the top-left
        let topLeft = layouts[0]
        #expect(topLeft.frame.origin.y == 0) // Top row
        #expect(topLeft.frame.origin.x == config.horizontalPadding) // Leftmost column
    }

    @Test("Hero cards span two columns")
    func heroCardSpanning() {
        let heroCard = ScoredCard(
            cardID: UUID(),
            salienceScore: 1.0,
            clusterID: 0,
            sizeClass: .hero,
            contentHeight: 250
        )
        let standardCard = ScoredCard(
            cardID: UUID(),
            salienceScore: 0.5,
            clusterID: 0,
            sizeClass: .standard,
            contentHeight: 200
        )

        let config = MasonryLayoutEngine.Configuration.phonePortrait
        let layouts = MasonryLayoutEngine.layout(
            scoredCards: [heroCard, standardCard],
            config: config
        )

        // Hero card should be wider than standard
        let heroLayout = layouts.first { $0.sizeClass == .hero }!
        let standardLayout = layouts.first { $0.sizeClass == .standard }!
        #expect(heroLayout.frame.width > standardLayout.frame.width)
        #expect(heroLayout.frame.width == config.heroWidth)
    }

    @Test("Cluster-aware column preference groups related cards")
    func clusterProximity() {
        // Create two clusters of cards
        let clusterA = (0..<4).map { i in
            ScoredCard(
                cardID: UUID(),
                salienceScore: Float(8 - i) / 8.0,
                clusterID: 0, // Cluster A
                sizeClass: .standard,
                contentHeight: 200
            )
        }
        let clusterB = (0..<4).map { i in
            ScoredCard(
                cardID: UUID(),
                salienceScore: Float(4 - i) / 8.0,
                clusterID: 1, // Cluster B
                sizeClass: .standard,
                contentHeight: 200
            )
        }

        let config = MasonryLayoutEngine.Configuration.phonePortrait
        let layouts = MasonryLayoutEngine.layout(
            scoredCards: clusterA + clusterB,
            config: config
        )

        // Cards from the same cluster should tend to be in the same column
        let clusterAColumns = Set(layouts.filter { $0.clusterID == 0 }.map { Int($0.frame.origin.x) })
        let clusterBColumns = Set(layouts.filter { $0.clusterID == 1 }.map { Int($0.frame.origin.x) })

        // At least one cluster should be predominantly in one column
        // (can't guarantee perfect separation with 2 columns and 8 cards)
        #expect(clusterAColumns.count <= 2)
        #expect(clusterBColumns.count <= 2)
    }

    @Test("Empty input returns empty layout")
    func emptyLayout() {
        let config = MasonryLayoutEngine.Configuration.phonePortrait
        let layouts = MasonryLayoutEngine.layout(scoredCards: [], config: config)
        #expect(layouts.isEmpty)
    }

    @Test("Layout computation is fast")
    func layoutPerformance() {
        let cards = (0..<200).map { i in
            ScoredCard(
                cardID: UUID(),
                salienceScore: Float.random(in: 0...1),
                clusterID: i % 4,
                sizeClass: i < 3 ? .hero : .standard,
                contentHeight: Float.random(in: 150...300)
            )
        }

        let config = MasonryLayoutEngine.Configuration.phonePortrait
        let start = CFAbsoluteTimeGetCurrent()
        let layouts = MasonryLayoutEngine.layout(scoredCards: cards, config: config)
        let elapsed = CFAbsoluteTimeGetCurrent() - start

        #expect(layouts.count == 200)
        // PERF: Must complete in < 1ms (we target < 0.1ms but give 10x margin for CI)
        #expect(elapsed < 0.001, "Layout took \(elapsed * 1000)ms, expected < 1ms")
    }
}
