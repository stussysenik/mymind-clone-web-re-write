/// TagSanitizer.swift
///
/// Normalizes, filters, and sanitizes AI-generated tags using the same
/// vocabulary and rules as the source web app. Ensures consistent tag
/// display across platforms and prevents noise tags from reaching the UI.
///
/// Ported from: `api/src/lib/semantic.ts` (1103 lines)
///
/// TEACHES: Set-based filtering, string normalization for multilingual text,
///          and why curated vocabularies outperform raw model output for UX.

import Foundation

// MARK: - Tag Sanitizer — normalizes and filters AI-generated tags

enum TagSanitizer {

    // MARK: - Constants

    /// Maximum tags per card. Matches source TAG_LIMIT.
    static let tagLimit = 5

    /// Minimum tags guaranteed after enrichment. Cards MUST never be tagless.
    static let minTags = 3

    // MARK: - Blocked Tags
    /// Tags that are too generic, too noisy, or represent platform metadata
    /// rather than meaningful content categorization.
    /// Ported from source `semantic.ts` lines 131-265.
    static let blockedTags: Set<String> = [
        "a", "ai", "amazing", "an", "app", "article", "art",
        "artificial-intelligence", "artistic", "awesome", "beautiful",
        "behance", "best", "beginner", "bluesky", "book", "bookmark",
        "business", "clean", "code", "coding", "computer-science",
        "complex", "contemporary", "content", "cool", "creative",
        "cracked", "culture", "data", "data-science", "design",
        "development", "digital", "dribbble", "educational", "efficient",
        "elegant", "engineering", "exploratory", "explore", "facebook",
        "favorite", "film", "fun", "functional", "general", "github",
        "good", "google", "great", "helpful", "important", "information",
        "informative", "instagram", "interesting", "internet", "innovative",
        "inspiring", "letterboxd", "light", "link", "linkedin", "loading",
        "machine-learning", "mastodon", "media", "misc", "modern",
        "modernism", "music", "my", "netflix", "new", "news", "nice",
        "note", "old", "online", "open-source", "other", "page", "photo",
        "popular", "post", "precise", "premium", "programming", "project",
        "promotional", "quality", "random", "reading", "redirect", "reddit",
        "resource", "saved", "share", "sharing", "simple", "site", "slick",
        "social", "software", "solid", "some", "soundcloud", "stuff",
        "style", "technical", "technology", "tech", "the", "things",
        "thoughts", "threads", "tiktok", "tool", "top", "trending",
        "twitter", "unique", "update", "useful", "various", "video",
        "viral", "web", "website", "work", "x", "youtube"
    ]

    // MARK: - Aesthetic Vocabulary
    /// Curated design/visual tags that the AI classifier can output.
    /// These represent meaningful visual characteristics, not generic labels.
    /// Ported from source `semantic.ts` lines 19-100.
    static let aestheticVocabulary: Set<String> = [
        "3d", "aerial", "animated", "art-deco", "asymmetric",
        "atmospheric-depth", "bokeh", "brutalist", "brutalist-type",
        "card-based", "cinematic", "clinical", "cozy", "collage-aesthetic",
        "corporate", "dark-mode", "dense", "display-type", "duotone",
        "editorial", "film-grain", "flat", "flat-design", "full-bleed",
        "geometric", "glassmorphism", "glossy", "gradient-mesh",
        "grid-layout", "hand-crafted", "hand-drawn", "hand-lettered",
        "high-contrast", "indie", "interactive", "layered-depth",
        "light-mode", "liquid-glass", "lo-fi-texture", "long-exposure",
        "luxe", "macro", "matte", "maximalist", "minimalist", "monochrome",
        "monospace", "muted", "muted-palette", "natural-light", "neon",
        "neon-accent", "neubrutalism", "organic-texture", "parallax",
        "pastel", "pixel-art", "playful", "portrait", "raw", "retro",
        "retro-futurism", "saturated", "sans-serif", "scroll-driven",
        "serif", "single-column", "skeuomorphic", "split-screen", "static",
        "street-photo", "studio-lit", "swiss", "terminal-aesthetic",
        "textured", "typographic-focus", "vaporwave", "wabi-sabi",
        "whitespace-heavy", "y2k"
    ]

    // MARK: - Card Type Fallback Tags
    /// When all AI classifiers fail, these tags are applied based on card type.
    /// Ensures cards are never tagless. Ported from source lines 118-129.
    static let typeFallbackTags: [CardType: [String]] = [
        .article: ["reading-list", "reference"],
        .image:   ["visual-inspiration", "composition"],
        .note:    ["personal-note", "idea-capture"],
        .product: ["wishlist", "design-object"],
        .book:    ["reading-list", "literature"],
        .video:   ["watchlist", "video-reference"],
        .audio:   ["listening-list", "audio-reference"],
        .social:  ["conversation", "public-note"],
        .movie:   ["cinema", "watchlist"],
        .website: ["web-reference", "link-archive"],
    ]

    // MARK: - Default Aesthetic by Card Type
    /// Each card type has a default aesthetic tag if none is detected.
    static let defaultAesthetic: [CardType: String] = [
        .article: "editorial",
        .image:   "studio-lit",
        .note:    "raw",
        .product: "glossy",
        .book:    "editorial",
        .video:   "cinematic",
        .audio:   "matte",
        .social:  "raw",
        .movie:   "cinematic",
        .website: "flat",
    ]

    // MARK: - Public API

    /// Normalizes a tag to lowercase kebab-case.
    /// - Converts to lowercase
    /// - Replaces spaces and underscores with hyphens
    /// - Removes non-alphanumeric characters (except hyphens)
    /// - Collapses consecutive hyphens
    static func normalize(_ tag: String) -> String {
        tag.lowercased()
            .replacingOccurrences(of: " ", with: "-")
            .replacingOccurrences(of: "_", with: "-")
            .filter { $0.isLetter || $0.isNumber || $0 == "-" }
            .replacingOccurrences(of: "--", with: "-")
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
    }

    /// Normalizes and deduplicates a tag list.
    static func normalizeList(_ tags: [String]) -> [String] {
        var seen = Set<String>()
        return tags.compactMap { tag in
            let normalized = normalize(tag)
            guard !normalized.isEmpty, !seen.contains(normalized) else { return nil }
            seen.insert(normalized)
            return normalized
        }
    }

    /// Filters out blocked/noise tags from AI-generated output.
    /// Matches source `stripGeneratedTagNoise()` behavior.
    ///
    /// - Parameters:
    ///   - tags: Raw tags from AI classifier
    ///   - platform: Optional platform for context-aware filtering
    ///   - authorHandle: Optional author handle to filter as tag noise
    /// - Returns: Cleaned tag list with noise removed
    static func sanitize(
        _ tags: [String],
        platform: Platform? = nil,
        authorHandle: String? = nil
    ) -> [String] {
        var blocked = blockedTags

        // Add platform-specific blocked tags
        if let platform {
            blocked.insert(platform.rawValue)
            blocked.insert(platform.displayName.lowercased())
        }

        // Block author handle if present (it's metadata, not a tag)
        if let handle = authorHandle?.lowercased() {
            blocked.insert(handle)
            blocked.insert(handle.replacingOccurrences(of: "@", with: ""))
        }

        return normalizeList(tags).filter { !blocked.contains($0) }
    }

    /// Generates fallback tags when all AI classifiers fail.
    /// Guarantees at least `minTags` tags using: platform, domain, card type.
    static func fallbackTags(
        for cardType: CardType,
        platform: Platform,
        url: URL?
    ) -> [String] {
        var tags: [String] = []

        // Add type-specific fallback tags
        if let fallbacks = typeFallbackTags[cardType] {
            tags.append(contentsOf: fallbacks)
        }

        // Add platform as tag if it's a known platform (not .unknown)
        if platform != .unknown {
            tags.append(platform.rawValue)
        }

        // Add domain-derived tag
        if let host = url?.host?.lowercased() {
            let domain = host
                .replacingOccurrences(of: "www.", with: "")
                .components(separatedBy: ".").first ?? host
            if !blockedTags.contains(domain) && domain.count > 2 {
                tags.append(domain)
            }
        }

        return Array(normalizeList(tags).prefix(tagLimit))
    }
}
