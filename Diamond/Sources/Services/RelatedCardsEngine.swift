import Foundation

// MARK: - Related Cards Engine

struct RelatedCardMatch: Identifiable {
    let card: Card
    let score: Float

    var id: UUID { card.id }
}

enum RelatedCardsEngine {
    static func relatedCards(
        for source: Card,
        in cards: [Card],
        limit: Int = 4
    ) -> [RelatedCardMatch] {
        cards
            .filter { candidate in
                candidate.id != source.id && candidate.isActive
            }
            .compactMap { candidate in
                let score = similarityScore(between: source, and: candidate)
                guard score >= 0.18 else { return nil }
                return RelatedCardMatch(card: candidate, score: score)
            }
            .sorted { lhs, rhs in
                if abs(lhs.score - rhs.score) > 0.0001 {
                    return lhs.score > rhs.score
                }

                return lhs.card.updatedAt > rhs.card.updatedAt
            }
            .prefix(limit)
            .map { $0 }
    }

    static func similarityScore(between source: Card, and candidate: Card) -> Float {
        let semanticScore = normalizedCosineSimilarity(source.embedding, candidate.embedding)
        let tagScore = jaccardSimilarity(source.tags, candidate.tags)
        let typeScore: Float = source.cardType == candidate.cardType ? 1.0 : 0.0
        let platformScore: Float = source.platform == candidate.platform && source.platform != .unknown ? 1.0 : 0.0

        return semanticScore * 0.55
            + tagScore * 0.25
            + typeScore * 0.10
            + platformScore * 0.10
    }

    private static func normalizedCosineSimilarity(_ lhs: [Float]?, _ rhs: [Float]?) -> Float {
        guard let lhs, let rhs, lhs.count == rhs.count, !lhs.isEmpty else { return 0 }

        var dot: Float = 0
        var lhsMagnitude: Float = 0
        var rhsMagnitude: Float = 0

        for index in lhs.indices {
            dot += lhs[index] * rhs[index]
            lhsMagnitude += lhs[index] * lhs[index]
            rhsMagnitude += rhs[index] * rhs[index]
        }

        guard lhsMagnitude > 0, rhsMagnitude > 0 else { return 0 }

        let cosine = dot / (sqrt(lhsMagnitude) * sqrt(rhsMagnitude))
        let normalized = (cosine + 1) / 2
        return min(max(normalized, 0), 1)
    }

    private static func jaccardSimilarity(_ lhs: [String], _ rhs: [String]) -> Float {
        let lhsSet = Set(TagSanitizer.normalizeList(lhs))
        let rhsSet = Set(TagSanitizer.normalizeList(rhs))
        let union = lhsSet.union(rhsSet)

        guard !union.isEmpty else { return 0 }

        let intersection = lhsSet.intersection(rhsSet)
        return Float(intersection.count) / Float(union.count)
    }
}
