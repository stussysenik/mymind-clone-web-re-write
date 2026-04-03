import Foundation

// MARK: - Tag Candidate Extractor

enum TagCandidateExtractor {

    static func extract(
        cardType: CardType,
        platform: Platform,
        url: URL?,
        title: String?,
        description: String?,
        bodyText: String?,
        existingTags: [String]
    ) -> [String] {
        var weightedTokens: [String] = []
        weightedTokens.append(contentsOf: tokenize(title, weight: 3))
        weightedTokens.append(contentsOf: tokenize(description, weight: 2))
        weightedTokens.append(contentsOf: tokenize(bodyText, weight: 1))
        let rankedCandidates = rankedTags(from: weightedTokens)

        var combinedTags = existingTags
        combinedTags.append(contentsOf: rankedCandidates)
        combinedTags = TagSanitizer.sanitize(combinedTags, platform: platform)

        let fallbackTags = TagSanitizer.fallbackTags(for: cardType, platform: platform, url: url)
        for fallback in fallbackTags where !combinedTags.contains(fallback) {
            combinedTags.append(fallback)
        }

        if let aesthetic = TagSanitizer.defaultAesthetic[cardType], !combinedTags.contains(aesthetic) {
            combinedTags.append(aesthetic)
        }

        return Array(combinedTags.prefix(TagSanitizer.tagLimit))
    }

    private static func tokenize(_ text: String?, weight: Int) -> [String] {
        guard let text, !text.isEmpty else { return [] }

        let normalizedTokens = text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .map(TagSanitizer.normalize)
            .filter { token in
                token.count >= 4 && !TagSanitizer.blockedTags.contains(token)
            }

        guard weight > 1 else { return normalizedTokens }
        return Array(repeating: normalizedTokens, count: weight).flatMap { $0 }
    }

    private static func rankedTags(from tokens: [String]) -> [String] {
        let frequencies = tokens.reduce(into: [String: Int]()) { partialResult, token in
            partialResult[token, default: 0] += 1
        }

        return frequencies
            .sorted { lhs, rhs in
                if lhs.value == rhs.value {
                    return lhs.key < rhs.key
                }

                return lhs.value > rhs.value
            }
            .map(\.key)
            .prefix(3)
            .map { $0 }
    }
}
