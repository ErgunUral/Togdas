import XCTest
@testable import ToqdasCore

final class GeminiInsightTests: XCTestCase {
    private let days: [DrivingStatsStore.DailySummary] = [
        .init(date: "2026-12-23", km: 27.3, startPercent: 81, endPercent: 71),
    ]

    func testRequestUsesGenerateContentWithKeyHeaderAndNoKeyInURL() throws {
        let req = try GeminiInsight.request(apiKey: " g-test ", prompt: "özet", days: days)
        XCTAssertEqual(req.httpMethod, "POST")
        XCTAssertEqual(req.value(forHTTPHeaderField: "x-goog-api-key"), "g-test")
        XCTAssertTrue(req.url?.absoluteString.hasSuffix(":generateContent") == true)
        XCTAssertFalse(req.url?.absoluteString.contains("g-test") == true)
    }

    func testBodyHasContentsAndNumbersOnly() throws {
        let req = try GeminiInsight.request(apiKey: "k", prompt: "özet", days: days)
        let text = String(decoding: try XCTUnwrap(req.httpBody), as: UTF8.self)
        XCTAssertTrue(text.contains("\"contents\""))
        XCTAssertTrue(text.contains("2026-12-23"))
        XCTAssertFalse(text.contains("VIN"))
    }

    func testMissingKeyRejected() {
        XCTAssertThrowsError(try GeminiInsight.request(apiKey: " ", prompt: "x", days: days))
    }

    func testParseJoinsCandidateParts() throws {
        let raw = #"{"candidates":[{"content":{"parts":[{"text":"Bir. "},{"text":"İki."}]}}]}"#
        XCTAssertEqual(try GeminiInsight.parse(Data(raw.utf8)), "Bir. İki.")
    }

    func testParseRejectsEmpty() {
        XCTAssertThrowsError(try GeminiInsight.parse(Data(#"{"candidates":[]}"#.utf8)))
    }

    func testProviderDispatchUsesSeparateKeychainAccounts() {
        XCTAssertNotEqual(InsightProvider.claude.keychainAccount, InsightProvider.gemini.keychainAccount)
    }
}
