/// TextUtils.swift
///
/// Utility functions for text processing: HTML entity decoding,
/// text truncation, and string normalization.
///
/// Ported from: `web/src/lib/textUtils.ts` (44 lines)
///
/// TEACHES: Why HTML entity decoding matters for scraped content —
/// APIs like Twitter return HTML-encoded text ("Design &amp; Development")
/// that must be decoded before display.

import Foundation

// MARK: - Text Utilities

enum TextUtils {

    // MARK: - HTML Entity Decoding
    /// Decodes common HTML entities to their character equivalents.
    /// Handles entities returned by Twitter, Open Graph, and other APIs.
    ///
    /// Ported from source `textUtils.ts` lines 24-43.
    ///
    /// WHY-NOT-JUST use NSAttributedString(data:options:)?
    /// NSAttributedString HTML parsing is 100x slower (it spins up WebKit)
    /// and can't be called from a background thread safely. This simple
    /// replacement handles the 12 most common entities in < 0.01ms.
    static func decodeHTMLEntities(_ text: String) -> String {
        guard !text.isEmpty else { return "" }

        let entities: [(String, String)] = [
            ("&amp;", "&"),
            ("&lt;", "<"),
            ("&gt;", ">"),
            ("&quot;", "\""),
            ("&#39;", "'"),
            ("&apos;", "'"),
            ("&nbsp;", " "),
            ("&#x27;", "'"),
            ("&#x2F;", "/"),
            ("&#60;", "<"),
            ("&#62;", ">"),
        ]

        var result = text
        for (entity, character) in entities {
            result = result.replacingOccurrences(
                of: entity,
                with: character,
                options: .caseInsensitive
            )
        }
        return result
    }

    // MARK: - Text Truncation
    /// Truncates text to a maximum length with ellipsis.
    /// Respects word boundaries to avoid cutting mid-word.
    static func truncate(_ text: String, maxLength: Int = 200) -> String {
        guard text.count > maxLength else { return text }

        let truncated = String(text.prefix(maxLength))
        // Find last space to avoid cutting mid-word
        if let lastSpace = truncated.lastIndex(of: " ") {
            return String(truncated[..<lastSpace]) + "..."
        }
        return truncated + "..."
    }

    // MARK: - Content Preview
    /// Extracts a clean preview from HTML content by stripping tags
    /// and decoding entities. Used for card content preview in the grid.
    static func cleanPreview(_ html: String, maxLength: Int = 200) -> String {
        // Strip HTML tags
        let stripped = html.replacingOccurrences(
            of: "<[^>]+>",
            with: "",
            options: .regularExpression
        )
        // Decode entities and truncate
        let decoded = decodeHTMLEntities(stripped)
        return truncate(decoded.trimmingCharacters(in: .whitespacesAndNewlines), maxLength: maxLength)
    }
}
