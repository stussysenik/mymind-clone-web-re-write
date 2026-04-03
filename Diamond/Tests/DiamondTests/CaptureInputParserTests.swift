import Testing
import Foundation
@testable import Diamond

@Suite("Capture Input Parser")
struct CaptureInputParserTests {

    @Test("Single URL input is detected")
    func detectsSingleURL() throws {
        let result = CaptureInputParser.parse("https://example.com/post")
        #expect(result == .singleURL(try #require(URL(string: "https://example.com/post"))))
    }

    @Test("Batch URL input is detected")
    func detectsBatchURLs() throws {
        let result = CaptureInputParser.parse(
            """
            https://example.com/one
            https://example.com/two
            """
        )

        #expect(
            result == .batchURLs([
                try #require(URL(string: "https://example.com/one")),
                try #require(URL(string: "https://example.com/two"))
            ])
        )
    }

    @Test("Freeform text becomes a note")
    func detectsNote() {
        let result = CaptureInputParser.parse("Build a better capture flow with faster layout transitions.")
        #expect(result == .note("Build a better capture flow with faster layout transitions."))
    }

    @Test("Amazon links infer product cards")
    func infersProductType() throws {
        let url = try #require(URL(string: "https://amazon.com/dp/B08N5WRWNW"))
        #expect(CaptureInputParser.inferCardType(for: url) == .product)
    }

    @Test("YouTube links infer video cards")
    func infersVideoType() throws {
        let url = try #require(URL(string: "https://youtube.com/watch?v=abc"))
        #expect(CaptureInputParser.inferCardType(for: url) == .video)
    }
}
