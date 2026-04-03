import SwiftUI

// MARK: - Card Tile View

struct CardTileView: View {
    let card: Card
    let layout: CardLayout

    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    private var isHero: Bool {
        layout.sizeClass == .hero
    }

    private var mediaHeight: CGFloat {
        min(max(layout.frame.height * (isHero ? 0.64 : 0.56), 120), isHero ? 240 : 180)
    }

    private var previewText: String? {
        guard let content = card.content, !content.isEmpty else { return nil }
        return TextUtils.truncate(content, maxLength: isHero ? 110 : 70)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                LinearGradient(
                    colors: [
                        card.platformColor.opacity(0.40),
                        card.platformColor.opacity(0.18)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                LinearGradient(
                    colors: [
                        .clear,
                        Color.black.opacity(CardMetrics.gradientScrimEndAlpha)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: max(mediaHeight * 0.6, 80))
                .frame(maxHeight: .infinity, alignment: .bottom)

                HStack(spacing: 6) {
                    Image(systemName: card.platform.icon)
                    Text(card.platform.displayName)
                }
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.primary.opacity(0.85))
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

                VStack(alignment: .leading, spacing: 6) {
                    Text(card.title ?? card.platform.displayName)
                        .font(isHero ? .headline.weight(.semibold) : .subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(CardMetrics.titleMaxLines)

                    if card.processing {
                        Label(card.stage.rawValue.capitalized, systemImage: "sparkles")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Color.black.opacity(0.24), in: Capsule())
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: mediaHeight)
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(card.platformColor)
                    .frame(width: CardMetrics.platformBorderWidth)
                    .accessibilityHidden(true)
            }
            .clipShape(RoundedRectangle(cornerRadius: CardMetrics.innerCornerRadius))

            VStack(alignment: .leading, spacing: 10) {
                if let previewText {
                    Text(previewText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(isHero ? 3 : 2)
                }

                if !card.tags.isEmpty {
                    HStack(spacing: CardMetrics.interTagSpacing) {
                        ForEach(card.tags.prefix(3), id: \.self) { tag in
                            let tagColor = TagColors.color(for: tag)

                            Text(tag)
                                .font(.caption2.weight(.medium))
                                .padding(.horizontal, CardMetrics.tagPillPaddingH)
                                .padding(.vertical, 5)
                                .background(tagColor.background.opacity(0.55), in: Capsule())
                                .foregroundStyle(tagColor.text)
                        }
                    }
                }

                if differentiateWithoutColor {
                    Label(card.platform.displayName, systemImage: card.platform.icon)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(CardMetrics.contentPadding)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: CardMetrics.outerCornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: CardMetrics.outerCornerRadius)
                .stroke(Color.black.opacity(CardMetrics.cardOutlineOpacity), lineWidth: CardMetrics.cardOutlineWidth)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
    }

    private var accessibilityLabel: String {
        let title = card.title ?? card.platform.displayName
        let tags = card.tags.prefix(3).joined(separator: ", ")
        let stage = card.processing ? ", \(card.stage.rawValue)" : ""

        if tags.isEmpty {
            return "\(title), \(card.platform.displayName)\(stage)"
        }

        return "\(title), \(card.platform.displayName), tags: \(tags)\(stage)"
    }
}
