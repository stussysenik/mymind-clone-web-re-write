import Foundation

// MARK: - Card Visual Source

enum CardVisualSource: Hashable, Sendable {
    case bundleResource(name: String, ext: String)
    case file(URL)
    case remote(URL)

    init?(rawValue: String) {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        if trimmed.lowercased().hasPrefix("bundle://") {
            let resourceValue = String(trimmed.dropFirst("bundle://".count))
            let resourceURL = URL(fileURLWithPath: resourceValue)
            let resourceName = resourceURL.deletingPathExtension().lastPathComponent
            let resourceExtension = resourceURL.pathExtension.isEmpty ? "png" : resourceURL.pathExtension

            guard !resourceName.isEmpty else { return nil }
            self = .bundleResource(name: resourceName, ext: resourceExtension)
            return
        }

        if let url = URL(string: trimmed), let scheme = url.scheme?.lowercased() {
            switch scheme {
            case "http", "https":
                self = .remote(url)
                return
            case "file":
                self = .file(url)
                return
            default:
                break
            }
        }

        let resolvedFileURL: URL
        if trimmed.hasPrefix("/") {
            resolvedFileURL = URL(fileURLWithPath: trimmed)
        } else if let appSupportURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            resolvedFileURL = appSupportURL.appendingPathComponent(trimmed)
        } else {
            resolvedFileURL = URL(fileURLWithPath: trimmed)
        }

        self = .file(resolvedFileURL)
    }

    var cacheKey: String {
        switch self {
        case let .bundleResource(name, ext):
            return "bundle://\(name).\(ext)"
        case let .file(url):
            return url.absoluteString
        case let .remote(url):
            return url.absoluteString
        }
    }
}

extension Card {
    var displayTitle: String {
        firstNonEmpty(title, metadata.scrapedTitle) ?? platform.displayName
    }

    var displayPreviewText: String? {
        guard let preview = firstNonEmpty(metadata.summary, metadata.scrapedDescription, content) else {
            return nil
        }

        return TextUtils.truncate(preview, maxLength: 180)
    }

    var visualMediaSources: [CardVisualSource] {
        let rawCandidates = [imagePath, metadata.scrapedImageUrl] + (metadata.images ?? [])
        var sources: [CardVisualSource] = []
        var seen = Set<CardVisualSource>()

        for rawValue in rawCandidates.compactMap({ $0 }) {
            guard let source = CardVisualSource(rawValue: rawValue) else { continue }
            if seen.insert(source).inserted {
                sources.append(source)
            }
        }

        return sources
    }

    var primaryVisualSource: CardVisualSource? {
        visualMediaSources.first
    }

    var hasVisualMedia: Bool {
        primaryVisualSource != nil
    }

    var visualMediaCount: Int {
        visualMediaSources.count
    }

    var displayDomain: String? {
        guard let host = url?.host, !host.isEmpty else { return nil }

        if host.hasPrefix("www.") {
            return String(host.dropFirst(4))
        }

        return host
    }

    private func firstNonEmpty(_ values: String?...) -> String? {
        values.first { candidate in
            guard let candidate else { return false }
            return !candidate.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        } ?? nil
    }
}
