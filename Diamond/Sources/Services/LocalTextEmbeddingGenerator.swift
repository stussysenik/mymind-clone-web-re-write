import Foundation
import NaturalLanguage

// MARK: - Local Text Embedding Generator

enum LocalTextEmbeddingGenerator {
    private static let fallbackDimension = 128

    static func vector(for text: String) -> [Float] {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return [Float](repeating: 0, count: fallbackDimension)
        }

        let language = NLLanguageRecognizer.dominantLanguage(for: trimmed) ?? .english

        if let sentenceEmbedding = NLEmbedding.sentenceEmbedding(for: language),
           let vector = sentenceEmbedding.vector(for: trimmed) {
            return vector.map(Float.init)
        }

        if let wordEmbedding = NLEmbedding.wordEmbedding(for: language) {
            let words = trimmed
                .components(separatedBy: CharacterSet.alphanumerics.inverted)
                .filter { !$0.isEmpty }

            let vectors = words.compactMap { wordEmbedding.vector(for: $0.lowercased()) }
            if !vectors.isEmpty {
                var aggregate = [Double](repeating: 0, count: vectors[0].count)
                for vector in vectors {
                    for index in vector.indices {
                        aggregate[index] += vector[index]
                    }
                }

                let divisor = Double(vectors.count)
                return aggregate.map { Float($0 / divisor) }
            }
        }

        return hashedFallbackVector(for: trimmed)
    }

    private static func hashedFallbackVector(for text: String) -> [Float] {
        var vector = [Float](repeating: 0, count: fallbackDimension)
        let tokens = text.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted)

        for token in tokens where !token.isEmpty {
            let scalarSum = token.unicodeScalars.reduce(0) { partialResult, scalar in
                partialResult &+ Int(scalar.value)
            }
            let index = abs(scalarSum) % fallbackDimension
            vector[index] += 1
        }

        let norm = sqrt(vector.reduce(0) { $0 + ($1 * $1) })
        guard norm > 0 else { return vector }

        return vector.map { $0 / norm }
    }
}
