import Foundation

// MARK: - Scraped Document

struct ScrapedDocument: Sendable {
    let title: String?
    let description: String?
    let imageURL: String?
    let imageURLs: [String]
    let bodyText: String?
    let canonicalURL: URL?
}
