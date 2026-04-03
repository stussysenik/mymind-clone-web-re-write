import Foundation

// MARK: - Capture Input Parser

enum CaptureInputParser {

    enum ParsedCapture: Equatable, Sendable {
        case singleURL(URL)
        case batchURLs([URL])
        case note(String)
    }

    static func parse(_ input: String) -> ParsedCapture? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let lines = trimmed
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if lines.count > 1 {
            let urls = lines.compactMap(url(from:))
            if urls.count == lines.count {
                return .batchURLs(urls)
            }
        }

        if let detectedURL = url(from: trimmed), !trimmed.contains(" ") {
            return .singleURL(detectedURL)
        }

        return .note(trimmed)
    }

    static func makeCards(from parsedCapture: ParsedCapture) -> [Card] {
        switch parsedCapture {
        case let .singleURL(url):
            return [makeURLCard(from: url)]
        case let .batchURLs(urls):
            return urls.map(makeURLCard(from:))
        case let .note(text):
            return [makeNoteCard(from: text)]
        }
    }

    private static func makeURLCard(from url: URL) -> Card {
        let platform = PlatformDetector.detect(from: url)
        let cardType = inferCardType(for: url)
        let title = suggestedTitle(for: url)
        let tags = TagSanitizer.fallbackTags(for: cardType, platform: platform, url: url)

        var metadata = CardMetadata()
        metadata.platform = platform.rawValue
        metadata.scrapedTitle = title
        metadata.enrichmentSource = "queued-local"

        return Card(
            type: cardType,
            title: title,
            content: url.absoluteString,
            url: url,
            tags: tags,
            metadata: metadata,
            processing: true,
            enrichmentStage: .queued
        )
    }

    private static func makeNoteCard(from text: String) -> Card {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let firstLine = trimmed.components(separatedBy: .newlines).first ?? trimmed
        let title = TextUtils.truncate(firstLine, maxLength: 60)

        var metadata = CardMetadata()
        metadata.enrichmentSource = "manual"

        return Card(
            type: .note,
            title: title,
            content: trimmed,
            tags: TagSanitizer.fallbackTags(for: .note, platform: .unknown, url: nil),
            metadata: metadata,
            processing: false,
            enrichmentStage: .complete
        )
    }

    static func inferCardType(for url: URL) -> CardType {
        let platform = PlatformDetector.detect(from: url)

        if PlatformDetector.isVideoURL(url) {
            return .video
        }

        switch platform {
        case .amazon:
            return .product
        case .goodreads, .storygraph:
            return .book
        case .spotify:
            return .audio
        case .letterboxd, .imdb:
            return .movie
        case .twitter, .mastodon, .instagram, .reddit, .linkedin, .tiktok, .pinterest:
            return .social
        case .youtube:
            return .video
        default:
            return .article
        }
    }

    static func suggestedTitle(for url: URL) -> String {
        let host = (url.host ?? "Saved Link")
            .replacingOccurrences(of: "www.", with: "")
        let pathComponent = url.deletingPathExtension().lastPathComponent

        if !pathComponent.isEmpty && pathComponent != "/" {
            let normalizedPath = pathComponent
                .replacingOccurrences(of: "-", with: " ")
                .replacingOccurrences(of: "_", with: " ")
            return TextUtils.truncate("\(host) / \(normalizedPath)", maxLength: 60)
        }

        return host
    }

    private static func url(from candidate: String) -> URL? {
        let trimmed = candidate.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let normalized = trimmed.contains("://") ? trimmed : "https://\(trimmed)"
        guard
            let components = URLComponents(string: normalized),
            let scheme = components.scheme?.lowercased(),
            ["http", "https"].contains(scheme),
            let host = components.host,
            host.contains("."),
            let url = components.url
        else {
            return nil
        }

        return url
    }
}
