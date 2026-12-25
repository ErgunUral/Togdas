import XCTest
@testable import ToqdasCore

final class ClaudeInsightTests: XCTestCase {
    private let days: [DrivingStatsStore.DailySummary] = [
        .init(date: "2026-12-22", km: 66.1, startPercent: 64, endPercent: 81),
        .init(date: "2026-12-23", km: 27.3, startPercent: 81, endPercent: 71),
        .init(date: "2026-12-21", km: 5.5, startPercent: 69, endPercent: 64),
        .init(date: "2026-12-19", km: 57.6, startPercent: 92, endPercent: 71),
    ]

    func testRequestUsesMessagesEndpointWithBearerKeyAndVersion() throws {
        let req = try ClaudeInsight.request(apiKey: "  sk-test  ", prompt: "özet", days: days)
        XCTAssertEqual(req.url, ClaudeInsight.endpoint)
        XCTAssertEqual(req.httpMethod, "POST")
        XCTAssertEqual(req.value(forHTTPHeaderField: "Authorization"), "Bearer sk-test")
        XCTAssertEqual(req.value(forHTTPHeaderField: "anthropic-version"), ClaudeInsight.apiVersion)
        XCTAssertEqual(req.value(forHTTPHeaderField: "Content-Type"), "application/json")
    }

    func testBodyCarriesModelAndDailyNumbersOnly() throws {
        let req = try ClaudeInsight.request(apiKey: "k", prompt: "özet", days: days)
        let body = try XCTUnwrap(req.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(json["model"] as? String, ClaudeInsight.model)
        let text = String(decoding: body, as: UTF8.self)
        XCTAssertTrue(text.contains("2026-12-23"))
        XCTAssertFalse(text.contains("VIN"))
        XCTAssertFalse(text.contains("latitude"))
    }

    func testMissingKeyIsRejectedBeforeAnyRequest() {
        XCTAssertThrowsError(try ClaudeInsight.request(apiKey: "   ", prompt: "x", days: days)) { error in
            XCTAssertEqual(error as? ClaudeInsight.Failure, .noKey)
        }
    }

    func testParseJoinsTextBlocksAndSkipsOthers() throws {
        let raw = #"{"content":[{"type":"text","text":"Birinci. "},{"type":"tool_use","id":"x"},{"type":"text","text":"İkinci."}]}"#
        XCTAssertEqual(try ClaudeInsight.parse(Data(raw.utf8)), "Birinci. İkinci.")
    }

    func testParseRejectsEmptyAndMalformed() {
        XCTAssertThrowsError(try ClaudeInsight.parse(Data(#"{"content":[]}"#.utf8))) { error in
            XCTAssertEqual(error as? ClaudeInsight.Failure, .empty)
        }
        XCTAssertThrowsError(try ClaudeInsight.parse(Data("oops".utf8))) { error in
            XCTAssertEqual(error as? ClaudeInsight.Failure, .malformed)
        }
    }

    func testAggregateIgnoresShortAndChargingDaysForRate() {
        let agg = ClaudeInsight.aggregate(days)
        // Ölçülen günler: 27.3 km (81→71, 10 puan) ve 57.6 km (92→71, 21 puan).
        // 66.1 km günü (64→81) şarj sayılır; 5.5 km günü 20 km eşiğinin altında.
        XCTAssertEqual(agg.totalKm, 156.5, accuracy: 0.001)
        XCTAssertEqual(agg.ratePer100km ?? -1, 31 / 84.9 * 100, accuracy: 0.001)
    }
}
