import Testing
import Foundation
@testable import Diamond

@Suite("Card Visual Media")
struct CardVisualMediaTests {

    @Test("Resolves seeded bundle and remote imagery without duplicates")
    func visualSourceResolution() {
        let card = Card(type: .article, title: "Visual card")
        card.imagePath = "bundle://seed-local-intelligence.png"
        card.metadata.scrapedImageUrl = "https://example.com/cover.jpg"
        card.metadata.images = [
            "https://example.com/cover.jpg",
            "https://example.com/detail.jpg"
        ]

        let sources = card.visualMediaSources

        #expect(sources.count == 3)
        #expect(card.hasVisualMedia)

        if case let .bundleResource(name, ext) = sources[0] {
            #expect(name == "seed-local-intelligence")
            #expect(ext == "png")
        } else {
            Issue.record("Expected the first source to resolve as a bundled resource.")
        }
    }

    @Test("Remote metadata images qualify for hero sizing")
    func remotePreviewPromotesHeroSizing() {
        let visual = Card(type: .article, title: "Preview", createdAt: .now)
        visual.metadata.scrapedImageUrl = "https://example.com/preview.jpg"

        let plain = Card(type: .note, title: "Note", createdAt: .now.addingTimeInterval(-60))

        let context = CognitiveSalienceEngine.buildContext(cards: [visual, plain])
        let scored = CognitiveSalienceEngine.score(cards: [visual, plain], context: context)

        #expect(scored[0].cardID == visual.id)
        #expect(scored[0].sizeClass == .hero)
    }
}
