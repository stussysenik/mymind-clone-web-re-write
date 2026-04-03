import Testing
import Foundation
@testable import Diamond

@Suite("Related Cards")
struct RelatedCardsEngineTests {
    @Test("Semantic neighbors rank ahead of unrelated cards")
    func semanticRanking() {
        let source = Card(
            type: .article,
            title: "On-device inference",
            content: "Running compact local models well.",
            embedding: [1.0, 0.0],
            tags: ["core-ml", "offline"]
        )

        let closeMatch = Card(
            type: .article,
            title: "Offline model serving",
            content: "A compact path to local embeddings.",
            embedding: [0.9, 0.1],
            tags: ["offline", "retrieval"]
        )

        let farMatch = Card(
            type: .article,
            title: "Gardening notes",
            content: "Tomatoes and shade.",
            embedding: [-1.0, 0.0],
            tags: ["garden"]
        )

        let matches = RelatedCardsEngine.relatedCards(for: source, in: [source, farMatch, closeMatch], limit: 2)

        #expect(matches.count == 1)
        #expect(matches.first?.card.id == closeMatch.id)
    }

    @Test("Tag overlap fallback works without embeddings")
    func tagOverlapFallback() {
        let source = Card(
            type: .note,
            title: "Dense SwiftUI layouts",
            content: "Cards should feel intentional.",
            tags: ["swiftui", "density", "typography"]
        )

        let similar = Card(
            type: .note,
            title: "Readable grids",
            content: "Spacing and hierarchy matter.",
            tags: ["swiftui", "typography"]
        )

        let unrelated = Card(
            type: .note,
            title: "Weekend plans",
            content: "Buy groceries.",
            tags: ["personal"]
        )

        let matches = RelatedCardsEngine.relatedCards(for: source, in: [source, unrelated, similar])

        #expect(matches.count == 1)
        #expect(matches.first?.card.id == similar.id)
    }
}
