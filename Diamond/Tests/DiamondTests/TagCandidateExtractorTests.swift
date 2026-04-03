import Testing
import Foundation
@testable import Diamond

@Suite("Tag Candidate Extractor")
struct TagCandidateExtractorTests {

    @Test("Extracts ranked tags from descriptive text")
    func extractsTags() {
        let tags = TagCandidateExtractor.extract(
            cardType: .article,
            platform: .unknown,
            url: URL(string: "https://example.com/swiftui-layouts"),
            title: "SwiftUI layout transitions",
            description: "A focused guide to adaptive layout transitions and spring timing.",
            bodyText: "Adaptive layout transitions make SwiftUI interfaces feel spatial, fast, and intentional.",
            existingTags: []
        )

        #expect(tags.contains("swiftui"))
        #expect(tags.contains("layout") || tags.contains("transitions"))
        #expect(tags.count <= TagSanitizer.tagLimit)
    }

    @Test("Falls back to type defaults when source text is weak")
    func fallsBackToDefaults() {
        let tags = TagCandidateExtractor.extract(
            cardType: .note,
            platform: .unknown,
            url: nil,
            title: "Hi",
            description: nil,
            bodyText: "ok",
            existingTags: []
        )

        #expect(tags.contains("personal-note"))
        #expect(tags.contains("idea-capture"))
    }
}
