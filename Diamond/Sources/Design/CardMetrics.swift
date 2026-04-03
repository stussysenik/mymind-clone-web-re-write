/// CardMetrics.swift
///
/// All visual constants for card rendering: spacing, corner radii, border widths,
/// typography, and gradient parameters. These values drive both the SwiftUI
/// placeholder cards and the Metal instanced renderer.
///
/// TEACHES: The "concentric offset" principle (Jakub Krehel) —
/// when nesting rounded rectangles, the inner radius MUST equal
/// the outer radius minus the padding. This creates visually harmonious
/// nested shapes instead of the "pinched corner" effect you get
/// when inner and outer radii are the same.
///
/// REFERENCES:
/// - Jakub Krehel: "Details That Make Interfaces Feel Better"
/// - Apple TV+ card design: gradient scrim over hero imagery
/// - Source: web/src/index.css (card-base class)

import Foundation
import CoreGraphics

// MARK: - Card Metrics — the visual DNA of every card

enum CardMetrics {

    // MARK: - Corner Radii (Concentric Offset)
    // The outer card radius is 16pt. The inner content radius (inside the
    // 3px platform border) is 16 - 3 = 13pt. This concentric relationship
    // makes the card feel cohesive rather than having mismatched curves.
    static let outerCornerRadius: CGFloat = 16
    static let platformBorderWidth: CGFloat = 3
    static let innerCornerRadius: CGFloat = outerCornerRadius - platformBorderWidth // 13pt

    // MARK: - Card Outline (Krehel Pattern)
    // A 1px black outline at 10% opacity creates subtle definition between
    // cards without being visually heavy. This is especially effective
    // when cards have light images that blend into the background.
    static let cardOutlineWidth: CGFloat = 1
    static let cardOutlineOpacity: CGFloat = 0.10

    // MARK: - Gradient Scrim (Apple TV+ Pattern)
    // The scrim darkens the bottom portion of the card image so title text
    // is readable over any image content. The gradient goes from fully
    // transparent to 65% black over the bottom 45% of the image.
    static let gradientScrimStartAlpha: CGFloat = 0.0
    static let gradientScrimEndAlpha: CGFloat = 0.65
    static let gradientScrimHeightFraction: CGFloat = 0.45

    // MARK: - Tag Pills
    static let tagPillHeight: CGFloat = 22
    static let tagPillCornerRadius: CGFloat = 6
    static let tagPillPaddingH: CGFloat = 8
    static let tagPillFontSize: CGFloat = 11
    static let maxVisibleTags: Int = 4
    static let interTagSpacing: CGFloat = 6

    // MARK: - Title Typography
    // SF Pro Display Semibold at 15pt. When overlaid on the gradient scrim,
    // white text with a subtle shadow provides consistent readability
    // regardless of the underlying image content.
    static let titleFontSize: CGFloat = 15
    static let titleMaxLines: Int = 2

    // MARK: - Content Area
    static let contentPadding: CGFloat = 12
    static let tagSectionTopPadding: CGFloat = 8

    // MARK: - Image Aspect Ratio Constraints
    // Card images are clamped to this range to prevent extremely tall
    // or extremely wide cards from breaking the masonry grid rhythm.
    // The range covers common image ratios: 5:6 to 1:2.
    static let minAspectRatio: CGFloat = 1.2  // width:height = 5:6
    static let maxAspectRatio: CGFloat = 2.0  // width:height = 1:2
    static let fallbackAspectRatio: CGFloat = 1.618 // Golden ratio (phi)

    // MARK: - Hero Card
    // Hero cards span 2 columns in the bento grid. Their height is
    // proportionally larger to maintain visual balance.
    static let heroColumnSpan: Int = 2
    static let maxHeroCardsPerViewport: Int = 3

    // MARK: - Grid Spacing
    static let gridGap: CGFloat = 12
    static let gridHorizontalPadding: CGFloat = 16
}
