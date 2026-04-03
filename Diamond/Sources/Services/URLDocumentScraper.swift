import Foundation
import SwiftSoup

// MARK: - URL Document Scraper

actor URLDocumentScraper {

    func scrape(url: URL) async -> ScrapedDocument? {
        do {
            var request = URLRequest(url: url)
            request.timeoutInterval = 12
            request.setValue("Diamond/1.0 (+https://diamond.local)", forHTTPHeaderField: "User-Agent")
            request.setValue("text/html,application/xhtml+xml", forHTTPHeaderField: "Accept")

            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
                return nil
            }

            let html = decodeHTML(from: data)
            let document = try SwiftSoup.parse(html, url.absoluteString)

            let scrapedTitle = firstNonEmpty(
                try metaContent(property: "og:title", in: document),
                try metaContent(name: "twitter:title", in: document),
                try document.title()
            )

            let scrapedDescription = firstNonEmpty(
                try metaContent(property: "og:description", in: document),
                try metaContent(name: "description", in: document),
                try metaContent(name: "twitter:description", in: document)
            )

            let scrapedImageURL = firstNonEmpty(
                try metaContent(property: "og:image", in: document),
                try metaContent(name: "twitter:image", in: document)
            )

            let bodyText = try document.body()?.text().trimmingCharacters(in: .whitespacesAndNewlines)
            let canonicalURL = try canonicalURL(in: document, fallbackURL: url)
            let scrapedImageURLs = try imageCandidates(in: document, baseURL: canonicalURL ?? url)

            return ScrapedDocument(
                title: scrapedTitle.flatMap(clean),
                description: scrapedDescription.flatMap(clean),
                imageURL: firstNonEmpty(scrapedImageURL, scrapedImageURLs.first),
                imageURLs: scrapedImageURLs,
                bodyText: bodyText.flatMap(cleanBody),
                canonicalURL: canonicalURL
            )
        } catch {
            return nil
        }
    }

    private func decodeHTML(from data: Data) -> String {
        let truncatedData = data.prefix(250_000)

        if let html = String(data: truncatedData, encoding: .utf8) {
            return html
        }

        if let html = String(data: truncatedData, encoding: .isoLatin1) {
            return html
        }

        return String(decoding: truncatedData, as: UTF8.self)
    }

    private func metaContent(name: String? = nil, property: String? = nil, in document: Document) throws -> String? {
        let selector: String

        if let name {
            selector = "meta[name=\(name)]"
        } else if let property {
            selector = "meta[property=\(property)]"
        } else {
            return nil
        }

        return try document.select(selector).first()?.attr("content")
    }

    private func canonicalURL(in document: Document, fallbackURL: URL) throws -> URL? {
        if let canonicalLink = try document.select("link[rel=canonical]").first()?.attr("href"),
           let url = URL(string: canonicalLink) {
            return url
        }

        return fallbackURL
    }

    private func clean(_ text: String) -> String {
        TextUtils.decodeHTMLEntities(text).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func cleanBody(_ text: String) -> String {
        TextUtils.truncate(
            TextUtils.decodeHTMLEntities(text).trimmingCharacters(in: .whitespacesAndNewlines),
            maxLength: 1200
        )
    }

    private func imageCandidates(in document: Document, baseURL: URL) throws -> [String] {
        var resolvedURLs: [String] = []
        var seen = Set<String>()

        try appendImageCandidates(from: document.select("meta[property=og:image]"), attribute: "content", baseURL: baseURL, into: &resolvedURLs, seen: &seen)
        try appendImageCandidates(from: document.select("meta[name=twitter:image]"), attribute: "content", baseURL: baseURL, into: &resolvedURLs, seen: &seen)
        try appendImageCandidates(from: document.select("article img[src]"), attribute: "src", baseURL: baseURL, into: &resolvedURLs, seen: &seen)
        try appendImageCandidates(from: document.select("main img[src]"), attribute: "src", baseURL: baseURL, into: &resolvedURLs, seen: &seen)
        try appendImageCandidates(from: document.select("img[src]"), attribute: "src", baseURL: baseURL, into: &resolvedURLs, seen: &seen)

        return Array(resolvedURLs.prefix(6))
    }

    private func appendImageCandidates(
        from elements: Elements,
        attribute: String,
        baseURL: URL,
        into resolvedURLs: inout [String],
        seen: inout Set<String>
    ) throws {
        for element in elements.array() {
            let rawValue = try element.attr(attribute).trimmingCharacters(in: .whitespacesAndNewlines)
            guard let resolvedURL = normalizedImageURL(from: rawValue, baseURL: baseURL) else { continue }
            if seen.insert(resolvedURL.absoluteString).inserted {
                resolvedURLs.append(resolvedURL.absoluteString)
            }
        }
    }

    private func normalizedImageURL(from rawValue: String, baseURL: URL) -> URL? {
        guard !rawValue.isEmpty, !rawValue.lowercased().hasPrefix("data:") else { return nil }

        let resolvedURL = URL(string: rawValue, relativeTo: baseURL)?.absoluteURL
        guard let resolvedURL else { return nil }

        let scheme = resolvedURL.scheme?.lowercased()
        guard scheme == "http" || scheme == "https" else { return nil }

        return resolvedURL
    }

    private func firstNonEmpty(_ values: String?...) -> String? {
        values.first { candidate in
            guard let candidate else { return false }
            return !candidate.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        } ?? nil
    }
}
