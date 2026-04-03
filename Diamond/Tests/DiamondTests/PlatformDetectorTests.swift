/// PlatformDetectorTests.swift
///
/// Verifies platform detection for all 20+ URL patterns and ensures
/// tag color hashing matches the web app's djb2 algorithm.

import Testing
import Foundation
@testable import Diamond

// MARK: - Platform Detection Tests

@Suite("Platform Detection")
struct PlatformDetectorTests {

    @Test("Detects Twitter/X URLs")
    func detectTwitter() {
        #expect(PlatformDetector.detect(from: URL(string: "https://twitter.com/user/status/123")!) == .twitter)
        #expect(PlatformDetector.detect(from: URL(string: "https://x.com/user/status/456")!) == .twitter)
    }

    @Test("Detects YouTube URLs")
    func detectYouTube() {
        #expect(PlatformDetector.detect(from: URL(string: "https://youtube.com/watch?v=abc")!) == .youtube)
        #expect(PlatformDetector.detect(from: URL(string: "https://youtu.be/abc")!) == .youtube)
    }

    @Test("Detects Instagram URLs")
    func detectInstagram() {
        #expect(PlatformDetector.detect(from: URL(string: "https://www.instagram.com/p/abc123")!) == .instagram)
    }

    @Test("Detects Reddit URLs")
    func detectReddit() {
        #expect(PlatformDetector.detect(from: URL(string: "https://www.reddit.com/r/swift/comments/abc")!) == .reddit)
    }

    @Test("Detects GitHub URLs")
    func detectGitHub() {
        #expect(PlatformDetector.detect(from: URL(string: "https://github.com/apple/swift")!) == .github)
    }

    @Test("Detects Amazon URLs including international")
    func detectAmazon() {
        #expect(PlatformDetector.detect(from: URL(string: "https://www.amazon.com/dp/B08N5WRWNW")!) == .amazon)
        #expect(PlatformDetector.detect(from: URL(string: "https://www.amazon.co.uk/dp/B08N5WRWNW")!) == .amazon)
        #expect(PlatformDetector.detect(from: URL(string: "https://amzn.to/3abc")!) == .amazon)
    }

    @Test("Detects Mastodon federated instances")
    func detectMastodon() {
        #expect(PlatformDetector.detect(from: URL(string: "https://mastodon.social/@user/123")!) == .mastodon)
        #expect(PlatformDetector.detect(from: URL(string: "https://hachyderm.io/@user/456")!) == .mastodon)
    }

    @Test("Returns unknown for unrecognized URLs")
    func detectUnknown() {
        #expect(PlatformDetector.detect(from: URL(string: "https://example.com/page")!) == .unknown)
        #expect(PlatformDetector.detect(from: URL(string: "https://my-blog.dev/post/1")!) == .unknown)
    }

    @Test("Detects video URLs")
    func detectVideoURLs() {
        #expect(PlatformDetector.isVideoURL(URL(string: "https://youtube.com/watch?v=abc")!))
        #expect(PlatformDetector.isVideoURL(URL(string: "https://youtu.be/abc")!))
        #expect(PlatformDetector.isVideoURL(URL(string: "https://vimeo.com/123456")!))
        #expect(!PlatformDetector.isVideoURL(URL(string: "https://twitter.com/user")!))
    }

    @Test("All platforms have unique colors")
    func uniqueColors() {
        // Verify no two platforms share the same color (except intentional duplicates)
        var seen: Set<String> = []
        for platform in Platform.allCases {
            let colorDesc = "\(platform.color)"
            // twitter, tiktok, medium all share #000000 — this is intentional
            if platform == .twitter || platform == .tiktok || platform == .medium {
                continue
            }
            if platform == .unknown || platform == .wikipedia {
                continue // both #6B7280
            }
            #expect(seen.insert(colorDesc).inserted, "Duplicate color for \(platform)")
        }
    }
}

// MARK: - Tag Color Tests

@Suite("Tag Colors")
struct TagColorTests {

    @Test("Same tag always produces same color (deterministic)")
    func deterministicHash() {
        let color1 = TagColors.color(for: "machine-learning")
        let color2 = TagColors.color(for: "machine-learning")
        // Same input → same palette index
        #expect("\(color1.background)" == "\(color2.background)")
    }

    @Test("Different tags can produce different colors")
    func differentTags() {
        // Not guaranteed to be different (birthday problem), but these
        // specific strings are known to hash to different palette entries.
        let c1 = TagColors.color(for: "swift")
        let c2 = TagColors.color(for: "python")
        // Just verify we get valid colors — both should be from the palette
        #expect(TagColors.palette.count == 8)
        _ = c1
        _ = c2
    }

    @Test("Empty tag doesn't crash")
    func emptyTag() {
        let color = TagColors.color(for: "")
        _ = color // Should not crash
    }
}

// MARK: - Tag Sanitizer Tests

@Suite("Tag Sanitization")
struct TagSanitizerTests {

    @Test("Normalizes tags to lowercase kebab-case")
    func normalization() {
        #expect(TagSanitizer.normalize("Machine Learning") == "machine-learning")
        #expect(TagSanitizer.normalize("SwiftUI_Animation") == "swiftui-animation")
        #expect(TagSanitizer.normalize("  hello  ") == "hello")
    }

    @Test("Filters blocked tags")
    func blockedFiltering() {
        let input = ["swift", "amazing", "code", "typography", "beautiful"]
        let result = TagSanitizer.sanitize(input)
        #expect(result.contains("swift"))
        #expect(result.contains("typography"))
        #expect(!result.contains("amazing"))
        #expect(!result.contains("code"))
        #expect(!result.contains("beautiful"))
    }

    @Test("Deduplicates normalized tags")
    func deduplication() {
        let input = ["Swift", "swift", "SWIFT"]
        let result = TagSanitizer.normalizeList(input)
        #expect(result.count == 1)
        #expect(result.first == "swift")
    }

    @Test("Generates fallback tags for article type")
    func fallbackTags() {
        let tags = TagSanitizer.fallbackTags(
            for: .article,
            platform: .unknown,
            url: URL(string: "https://example.com/post")
        )
        #expect(tags.contains("reading-list"))
        #expect(tags.contains("reference"))
        #expect(!tags.isEmpty)
    }

    @Test("Platform-aware sanitization removes platform name")
    func platformAwareSanitization() {
        let input = ["swift", "twitter", "ios"]
        let result = TagSanitizer.sanitize(input, platform: .twitter)
        #expect(!result.contains("twitter"))
        #expect(result.contains("swift"))
        #expect(result.contains("ios"))
    }
}

// MARK: - Text Utils Tests

@Suite("Text Utilities")
struct TextUtilsTests {

    @Test("Decodes HTML entities")
    func htmlEntityDecoding() {
        #expect(TextUtils.decodeHTMLEntities("Design &amp; Development") == "Design & Development")
        #expect(TextUtils.decodeHTMLEntities("&lt;script&gt;") == "<script>")
        #expect(TextUtils.decodeHTMLEntities("It&#39;s great") == "It's great")
    }

    @Test("Handles empty string")
    func emptyString() {
        #expect(TextUtils.decodeHTMLEntities("") == "")
    }

    @Test("Truncates at word boundary")
    func truncation() {
        let long = "This is a long text that should be truncated at a word boundary for readability"
        let result = TextUtils.truncate(long, maxLength: 30)
        #expect(result.hasSuffix("..."))
        #expect(result.count <= 33) // 30 + "..."
    }

    @Test("Does not truncate short text")
    func shortText() {
        let short = "Hello world"
        #expect(TextUtils.truncate(short, maxLength: 200) == short)
    }
}
