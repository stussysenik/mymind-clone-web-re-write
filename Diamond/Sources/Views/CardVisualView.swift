import SwiftUI
#if os(iOS)
import UIKit
private typealias PlatformImage = UIImage
#elseif os(macOS)
import AppKit
private typealias PlatformImage = NSImage
#endif

// MARK: - Card Visual View

struct CardVisualView: View {
    let card: Card
    let layout: CardLayout

    private var isHero: Bool {
        layout.sizeClass == .hero
    }

    private var displayedSources: [CardVisualSource] {
        Array(card.visualMediaSources.prefix(isHero ? 4 : 3))
    }

    var body: some View {
        Group {
            if displayedSources.count >= 3 {
                CardVisualMosaicView(card: card, sources: displayedSources)
            } else if let source = displayedSources.first {
                CardVisualImageView(card: card, source: source)
            } else {
                CardVisualFallbackView(card: card)
            }
        }
        .clipped()
    }
}

private struct CardVisualMosaicView: View {
    let card: Card
    let sources: [CardVisualSource]

    private var rows: [[CardVisualSource]] {
        stride(from: 0, to: sources.count, by: 2).map { index in
            Array(sources[index..<min(index + 2, sources.count)])
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let spacing = max(CardMetrics.gridGap / 3, 4)
            let rowCount = max(rows.count, 1)
            let rowHeight = (proxy.size.height - spacing * CGFloat(rowCount - 1)) / CGFloat(rowCount)

            VStack(spacing: spacing) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    HStack(spacing: spacing) {
                        ForEach(Array(row.enumerated()), id: \.element.cacheKey) { _, source in
                            CardVisualImageView(card: card, source: source)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }

                        if row.count == 1 {
                            Color.black.opacity(0.08)
                                .overlay {
                                    CardVisualFallbackView(card: card)
                                        .opacity(0.82)
                                }
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                    .frame(height: rowHeight)
                }
            }
        }
    }
}

private struct CardVisualImageView: View {
    let card: Card
    let source: CardVisualSource

    var body: some View {
        switch source {
        case let .remote(url):
            AsyncImage(url: url, transaction: .init(animation: .easeOut(duration: 0.24))) { phase in
                switch phase {
                case let .success(image):
                    image
                        .resizable()
                        .scaledToFill()
                case .empty:
                    CardVisualFallbackView(card: card)
                        .overlay {
                            ProgressView()
                                .controlSize(.small)
                                .tint(.white.opacity(0.85))
                        }
                case .failure:
                    CardVisualFallbackView(card: card)
                @unknown default:
                    CardVisualFallbackView(card: card)
                }
            }
        case let .bundleResource(name, ext):
            CardVisualLocalImageView(card: card, source: source, imageURL: bundledResourceURL(name: name, ext: ext))
        case let .file(url):
            CardVisualLocalImageView(card: card, source: source, imageURL: url)
        }
    }

    private func bundledResourceURL(name: String, ext: String) -> URL? {
        #if SWIFT_PACKAGE
        return Bundle.module.url(forResource: name, withExtension: ext)
        #else
        if let url = Bundle.main.url(forResource: name, withExtension: ext) {
            return url
        }

        return Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Resources")
        #endif
    }
}

private struct CardVisualLocalImageView: View {
    let card: Card
    let source: CardVisualSource
    let imageURL: URL?

    @State private var image: PlatformImage?

    var body: some View {
        Group {
            if let image {
                Image(platformImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                CardVisualFallbackView(card: card)
            }
        }
        .task(id: source.cacheKey) {
            image = loadImage()
        }
    }

    private func loadImage() -> PlatformImage? {
        guard let imageURL else { return nil }
        return PlatformImage(contentsOfFile: imageURL.path)
    }
}

private struct CardVisualFallbackView: View {
    let card: Card

    private var accentPalette: [Color] {
        let tagColors = card.tags.prefix(3).map { TagColors.color(for: $0).dot }
        return tagColors.isEmpty ? [card.platformColor, .accentOrange, Color.black] : [card.platformColor] + tagColors
    }

    private var keyword: String {
        let candidate = card.tags.first ?? card.displayDomain ?? card.platform.displayName
        return candidate.uppercased()
    }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(
                colors: [
                    accentPalette[0].opacity(0.95),
                    accentPalette[min(1, accentPalette.count - 1)].opacity(0.72),
                    Color.black.opacity(0.72)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(accentPalette[min(1, accentPalette.count - 1)].opacity(0.30))
                .frame(width: 200, height: 200)
                .blur(radius: 12)
                .offset(x: 76, y: -50)

            Circle()
                .fill(accentPalette[min(2, accentPalette.count - 1)].opacity(0.22))
                .frame(width: 140, height: 140)
                .blur(radius: 8)
                .offset(x: -28, y: -98)

            VStack(alignment: .leading, spacing: 8) {
                Text(keyword)
                    .font(.system(.headline, design: .rounded, weight: .black))
                    .foregroundStyle(.white.opacity(0.22))
                    .lineLimit(1)

                if let highlight = card.tags.dropFirst().first ?? card.displayDomain {
                    Text(highlight.uppercased())
                        .font(.system(.caption, design: .rounded, weight: .bold))
                        .foregroundStyle(.white.opacity(0.52))
                        .lineLimit(1)
                }
            }
            .padding(14)
        }
    }
}

private extension Image {
    init(platformImage: PlatformImage) {
        #if os(iOS)
        self.init(uiImage: platformImage)
        #elseif os(macOS)
        self.init(nsImage: platformImage)
        #endif
    }
}
