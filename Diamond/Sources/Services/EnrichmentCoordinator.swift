import Foundation
import SwiftData

// MARK: - Enrichment Coordinator

@MainActor
final class EnrichmentCoordinator {
    private let enrichmentService = OnDeviceEnrichmentService()
    private var inFlightCardIDs = Set<UUID>()

    func processQueuedCards(_ cards: [Card], modelContext: ModelContext) async {
        let candidates = cards.filter { $0.processing }

        for card in candidates where !inFlightCardIDs.contains(card.id) {
            await process(card: card, modelContext: modelContext)
        }
    }

    private func process(card: Card, modelContext: ModelContext) async {
        inFlightCardIDs.insert(card.id)
        defer { inFlightCardIDs.remove(card.id) }

        let snapshot = (
            id: card.id,
            cardType: card.cardType,
            url: card.url,
            title: card.title,
            content: card.content,
            tags: card.tags
        )

        do {
            card.processing = true
            card.stage = .scraping
            try modelContext.save()

            let scrapedDocument: ScrapedDocument?
            if let url = snapshot.url {
                scrapedDocument = await enrichmentService.scrape(url: url)
            } else {
                scrapedDocument = nil
            }

            card.stage = .analyzing
            try modelContext.save()

            card.stage = .extracting
            try modelContext.save()

            let result = await enrichmentService.enrich(
                cardType: snapshot.cardType,
                url: snapshot.url,
                title: snapshot.title,
                content: snapshot.content,
                existingTags: snapshot.tags,
                scrapedDocument: scrapedDocument
            )

            card.stage = .finalizing
            try modelContext.save()

            apply(result: result, to: card)
            try modelContext.save()
        } catch {
            card.processing = false
            card.stage = .complete
            card.metadata.enrichmentError = error.localizedDescription
            card.metadata.enrichmentFailedAt = .now
            try? modelContext.save()
        }
    }

    private func apply(result: EnrichmentResult, to card: Card) {
        if let title = result.title, !title.isEmpty {
            card.title = title
        }

        if let content = result.content, !content.isEmpty {
            card.content = content
        }

        card.tags = result.tags
        card.embedding = result.embedding
        card.processing = false
        card.stage = .complete
        card.updatedAt = .now

        card.metadata.enrichmentSource = result.resolvedBackendLabel
        card.metadata.summarySource = result.resolvedBackendLabel
        card.metadata.tagsSource = result.resolvedBackendLabel
        card.metadata.embeddingProvider = result.resolvedBackendLabel
        card.metadata.embeddingModel = result.resolvedBackendLabel
        card.metadata.embeddingDimension = result.embedding.count
        card.metadata.summary = result.summary
        card.metadata.scrapedTitle = result.scrapedTitle
        card.metadata.scrapedDescription = result.scrapedDescription
        card.metadata.scrapedImageUrl = result.imageURL
        card.metadata.images = result.imageURLs.isEmpty ? nil : result.imageURLs
    }
}
