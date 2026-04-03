import Foundation
import CoreGraphics
import Observation

// MARK: - Home View Model

@MainActor
@Observable
final class HomeViewModel {

    struct Entry: Identifiable {
        let id: UUID
        let card: Card
        let layout: CardLayout
    }

    var entries: [Entry] = []
    var totalHeight: CGFloat = 0

    @ObservationIgnored private let clusterer = SemanticClusterer()
    @ObservationIgnored private let defaults = UserDefaults.standard
    @ObservationIgnored private let recentSearchTermsKey = "diamond.recent-search-terms"
    @ObservationIgnored private let maxStoredSearchTerms = 5

    func refresh(cards: [Card], availableWidth: CGFloat, searchText: String) async {
        let filteredCards = filter(cards: cards, using: searchText)
        guard !filteredCards.isEmpty else {
            entries = []
            totalHeight = 0
            return
        }

        let clustering = await clusterer.cluster(
            snapshots: filteredCards.map { .init(id: $0.id, embedding: $0.embedding) }
        )

        let context = CognitiveSalienceEngine.buildContext(
            cards: filteredCards,
            recentSearchTags: storedSearchTerms.union(currentSearchTerms(from: searchText)),
            clusterCentrality: clustering.centrality,
            clusterAssignments: clustering.assignments
        )

        let scoredCards = CognitiveSalienceEngine.score(cards: filteredCards, context: context)
        let layouts = MasonryLayoutEngine.layout(
            scoredCards: scoredCards,
            config: configuration(for: availableWidth),
            spatialHints: spatialHints(from: filteredCards)
        )

        let cardsByID = Dictionary(uniqueKeysWithValues: filteredCards.map { ($0.id, $0) })
        entries = layouts.compactMap { layout in
            guard let card = cardsByID[layout.cardID] else { return nil }
            return Entry(id: layout.cardID, card: card, layout: layout)
        }
        totalHeight = max(MasonryLayoutEngine.totalHeight(from: layouts), 1)
    }

    func commitSearch(_ query: String) {
        let incomingTerms = Array(currentSearchTerms(from: query))
        guard !incomingTerms.isEmpty else { return }

        var orderedTerms: [String] = incomingTerms
        for existing in defaults.stringArray(forKey: recentSearchTermsKey) ?? [] where !orderedTerms.contains(existing) {
            orderedTerms.append(existing)
        }

        defaults.set(Array(orderedTerms.prefix(maxStoredSearchTerms)), forKey: recentSearchTermsKey)
    }

    private var storedSearchTerms: Set<String> {
        Set(defaults.stringArray(forKey: recentSearchTermsKey) ?? [])
    }

    private func currentSearchTerms(from query: String) -> Set<String> {
        let components = query
            .split(whereSeparator: { $0.isWhitespace || $0.isNewline || $0.isPunctuation })
            .map { TagSanitizer.normalize(String($0)) }
            .filter { !$0.isEmpty }

        return Set(components)
    }

    private func filter(cards: [Card], using query: String) -> [Card] {
        let terms = currentSearchTerms(from: query)
        guard !terms.isEmpty else { return cards }

        return cards.filter { card in
            let haystacks = [
                card.title?.lowercased(),
                card.content?.lowercased(),
                card.url?.absoluteString.lowercased(),
                card.metadata.summary?.lowercased(),
                card.platform.rawValue.lowercased(),
                card.platform.displayName.lowercased()
            ]

            return terms.allSatisfy { term in
                if card.tags.contains(where: { $0.localizedCaseInsensitiveContains(term) }) {
                    return true
                }

                return haystacks.contains { value in
                    value?.contains(term) == true
                }
            }
        }
    }

    private func configuration(for availableWidth: CGFloat) -> MasonryLayoutEngine.Configuration {
        let width = max(availableWidth, 320)
        let columnCount: Int

        switch width {
        case ..<700:
            columnCount = 2
        case ..<1024:
            columnCount = 3
        default:
            columnCount = 4
        }

        return MasonryLayoutEngine.Configuration(
            columnCount: columnCount,
            availableWidth: width,
            gap: CardMetrics.gridGap,
            horizontalPadding: CardMetrics.gridHorizontalPadding,
            viewportHeight: width > 700 ? 1024 : 844
        )
    }

    private func spatialHints(from cards: [Card]) -> [UUID: (x: Float, y: Float)] {
        var hints: [UUID: (x: Float, y: Float)] = [:]

        for card in cards {
            guard let x = card.spatialHintX, let y = card.spatialHintY else { continue }
            hints[card.id] = (x: x, y: y)
        }

        return hints
    }
}
