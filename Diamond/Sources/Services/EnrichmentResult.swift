import Foundation

// MARK: - Enrichment Result

struct EnrichmentResult: Sendable {
    let resolvedBackendLabel: String
    let title: String?
    let content: String?
    let summary: String?
    let tags: [String]
    let embedding: [Float]
    let imageURL: String?
    let imageURLs: [String]
    let scrapedTitle: String?
    let scrapedDescription: String?
}
