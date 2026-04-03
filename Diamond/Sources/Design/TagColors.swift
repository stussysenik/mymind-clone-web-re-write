/// TagColors.swift
///
/// Deterministic hash-based color assignment for tags. The same tag name
/// always resolves to the same color, providing visual traceability —
/// users can spot "machine-learning" (always purple) at a glance.
///
/// Ported from: `web/src/components/TagDisplay/TagDisplay.tsx` lines 19-44.
/// Uses the same djb2-like hash function and identical hex values to ensure
/// cross-platform color consistency between the web and iOS apps.
///
/// TEACHES: Why deterministic hashing matters for visual consistency,
///          and how a simple hash function maps strings to a fixed palette.

import SwiftUI

// MARK: - Tag Color System — deterministic visual traceability

enum TagColors {

    // MARK: - Tag Color Entry
    struct TagColor: Sendable {
        let background: Color   // Pastel/soft background
        let text: Color         // Darker legible text
        let dot: Color          // Accent dot indicator

        // Convenience initializer from hex values
        init(bg: UInt32, text: UInt32, dot: UInt32) {
            self.background = Color(hex: bg)
            self.text = Color(hex: text)
            self.dot = Color(hex: dot)
        }
    }

    // MARK: - 8-Color Palette
    /// Ported from `TAG_COLORS` in TagDisplay.tsx lines 19-28.
    /// Each entry pairs a soft background with a legible darker text color.
    /// The palette is designed for visual traceability in a card grid.
    static let palette: [TagColor] = [
        TagColor(bg: 0xE8F5E9, text: 0x2E7D32, dot: 0x10B981), // green
        TagColor(bg: 0xFFF3E0, text: 0xE65100, dot: 0xF97316), // orange
        TagColor(bg: 0xE3F2FD, text: 0x1565C0, dot: 0x3B82F6), // blue
        TagColor(bg: 0xFCE4EC, text: 0xC62828, dot: 0xEC4899), // red/pink
        TagColor(bg: 0xF3E5F5, text: 0x7B1FA2, dot: 0x8B5CF6), // purple
        TagColor(bg: 0xE0F7FA, text: 0x00838F, dot: 0x14B8A6), // cyan
        TagColor(bg: 0xFFF8E1, text: 0xF57F17, dot: 0xEAB308), // amber
        TagColor(bg: 0xEFEBE9, text: 0x4E342E, dot: 0xEF4444), // warm brown
    ]

    // MARK: - Deterministic Hash Color Assignment
    /// Maps a tag string to a color using a djb2-like hash.
    /// Identical to the JavaScript `getTagColor` function in TagDisplay.tsx.
    ///
    /// WHY-NOT-JUST use `tag.hashValue`?
    /// Swift's `Hashable` is randomized per process (ASLR).
    /// The same tag would get different colors across app launches.
    /// We need a DETERMINISTIC hash that also matches the web app's
    /// colors, so we port the exact same djb2-like algorithm.
    ///
    /// - Parameter tag: The tag string to colorize
    /// - Returns: A TagColor with background, text, and dot colors
    static func color(for tag: String) -> TagColor {
        var hash = 0
        for scalar in tag.unicodeScalars {
            // djb2-like hash: hash = char + ((hash << 5) - hash)
            // This is equivalent to: hash = char + hash * 31
            // Using &+ and &<< for wrapping arithmetic (no overflow crash)
            hash = Int(scalar.value) &+ ((hash &<< 5) &- hash)
        }
        return palette[abs(hash) % palette.count]
    }
}
