import Foundation

// MARK: - On-Device Enrichment Service

actor OnDeviceEnrichmentService {
    private let scraper = URLDocumentScraper()
    private let modelCatalog = OnDeviceModelCatalog()

    func scrape(url: URL) async -> ScrapedDocument? {
        await scraper.scrape(url: url)
    }

    func enrich(
        cardType: CardType,
        url: URL?,
        title: String?,
        content: String?,
        existingTags: [String],
        scrapedDocument: ScrapedDocument?,
        preferredBackend: LocalModelBackend = .storedPreference
    ) async -> EnrichmentResult {
        let resolvedBackend = modelCatalog.resolve(preferredBackend: preferredBackend)
        let platform = url.map(PlatformDetector.detect(from:)) ?? .unknown

        let canonicalTitle = firstNonEmpty(
            title,
            scrapedDocument?.title,
            url.map(CaptureInputParser.suggestedTitle(for:))
        )

        let canonicalContent = firstNonEmpty(
            content,
            scrapedDocument?.description,
            scrapedDocument?.bodyText
        )

        let summarySource = firstNonEmpty(
            scrapedDocument?.description,
            content,
            scrapedDocument?.bodyText,
            canonicalTitle
        ) ?? ""

        let tags = TagCandidateExtractor.extract(
            cardType: cardType,
            platform: platform,
            url: url,
            title: canonicalTitle,
            description: scrapedDocument?.description,
            bodyText: scrapedDocument?.bodyText,
            existingTags: existingTags
        )

        let embeddingText = [
            canonicalTitle,
            scrapedDocument?.description,
            scrapedDocument?.bodyText,
            canonicalContent
        ]
        .compactMap { $0 }
        .joined(separator: "\n")

        let embedding = LocalTextEmbeddingGenerator.vector(for: embeddingText)

        return EnrichmentResult(
            resolvedBackendLabel: resolvedBackend.activeLabel,
            title: canonicalTitle,
            content: canonicalContent,
            summary: TextUtils.truncate(summarySource, maxLength: 180),
            tags: tags,
            embedding: embedding,
            imageURL: scrapedDocument?.imageURL,
            imageURLs: scrapedDocument?.imageURLs ?? [],
            scrapedTitle: scrapedDocument?.title,
            scrapedDescription: scrapedDocument?.description
        )
    }

    private func firstNonEmpty(_ values: String?...) -> String? {
        values.first { candidate in
            guard let candidate else { return false }
            return !candidate.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        } ?? nil
    }
}
