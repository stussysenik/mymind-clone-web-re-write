import Testing
@testable import Diamond

@Suite("Local Text Embedding Generator")
struct LocalTextEmbeddingGeneratorTests {

    @Test("Embeddings are deterministic for the same input")
    func deterministicEmbedding() {
        let first = LocalTextEmbeddingGenerator.vector(for: "SwiftUI card animations and local-first search")
        let second = LocalTextEmbeddingGenerator.vector(for: "SwiftUI card animations and local-first search")

        #expect(first.count == second.count)
        #expect(first == second)
    }

    @Test("Embeddings are non-empty")
    func nonEmptyEmbedding() {
        let vector = LocalTextEmbeddingGenerator.vector(for: "Gemma-ready on-device enrichment for Diamond")
        #expect(!vector.isEmpty)
    }
}
