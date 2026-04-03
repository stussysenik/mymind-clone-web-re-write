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
        let fraction = card.hasVisualMedia ? (isHero ? 0.70 : 0.62) : (isHero ? 0.58 : 0.48)
        let minimum = card.hasVisualMedia ? (isHero ? 170.0 : 136.0) : 118.0
        let maximum = card.hasVisualMedia ? (isHero ? 290.0 : 220.0) : (isHero ? 220.0 : 168.0)
        return min(max(layout.frame.height * fraction, minimum), maximum)
    }

    private var previewText: String? {
        guard let preview = card.displayPreviewText else { return nil }
        return TextUtils.truncate(preview, maxLength: isHero ? 136 : 88)
    }

    private var relativeSavedLabel: String {
        Self.relativeFormatter.localizedString(for: card.createdAt, relativeTo: .now)
            .replacingOccurrences(of: " ago", with: "")
    }

    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter
    }()

    private var statusLabel: String? {
        if card.processing {
            return card.stage.rawValue.capitalized
        }

        if card.visualMediaCount > 1 {
            return "\(card.visualMediaCount) frames"
        }

        return nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                CardVisualView(card: card, layout: layout)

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

                VStack(spacing: 0) {
                    HStack(alignment: .top, spacing: 8) {
                        capsuleLabel(card.platform.displayName, systemImage: card.platform.icon)

                        Spacer(minLength: 8)

                        if let domain = card.displayDomain {
                            capsuleLabel(domain, systemImage: "globe")
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.top, 10)

                    Spacer()
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(card.displayTitle)
                        .font(isHero ? .headline.weight(.semibold) : .subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .lineLimit(CardMetrics.titleMaxLines)

                    if let statusLabel {
                        capsuleLabel(
                            statusLabel,
                            systemImage: card.processing ? "sparkles" : "photo.stack"
                        )
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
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

                ViewThatFits {
                    HStack(spacing: 8) {
                        if let domain = card.displayDomain {
                            metadataLabel(domain, systemImage: "link")
                        }
                        metadataLabel(relativeSavedLabel, systemImage: "clock")
                        if card.accessCount > 0 {
                            metadataLabel("\(card.accessCount)x", systemImage: "eye")
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        if let domain = card.displayDomain {
                            metadataLabel(domain, systemImage: "link")
                        }
                        HStack(spacing: 8) {
                            metadataLabel(relativeSavedLabel, systemImage: "clock")
                            if card.accessCount > 0 {
                                metadataLabel("\(card.accessCount)x", systemImage: "eye")
                            }
                        }
                    }
                }

                if !card.tags.isEmpty {
                    ViewThatFits {
                        HStack(spacing: CardMetrics.interTagSpacing) {
                            ForEach(card.tags.prefix(3), id: \.self) { tag in
                                tagPill(tag)
                            }
                        }

                        VStack(alignment: .leading, spacing: CardMetrics.interTagSpacing) {
                            ForEach(card.tags.prefix(2), id: \.self) { tag in
                                tagPill(tag)
                            }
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

    private func tagPill(_ tag: String) -> some View {
        let tagColor = TagColors.color(for: tag)

        return Text(tag)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, CardMetrics.tagPillPaddingH)
            .padding(.vertical, 5)
            .background(tagColor.background.opacity(0.55), in: Capsule())
            .foregroundStyle(tagColor.text)
    }

    private func capsuleLabel(_ title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(Color.black.opacity(0.34), in: Capsule())
    }

    private func metadataLabel(_ title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .font(.caption2.weight(.medium))
            .foregroundStyle(.secondary)
    }
}
