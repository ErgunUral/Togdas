import XCTest
@testable import ToqdasCore

final class WakeWordMatcherTests: XCTestCase {
    func testDetectsWakeWordAndKeepsQuestion() {
        XCTAssertTrue(WakeWordMatcher.detects("Toggy şarjım kaç"))
        XCTAssertEqual(WakeWordMatcher.remainder(after: "Toggy şarjım kaç"), "sarjim kac")
    }

    func testWakeWordAloneHasEmptyRemainder() {
        XCTAssertEqual(WakeWordMatcher.remainder(after: "toggy"), "")
    }

    func testCommonMisrecognitionsAccepted() {
        XCTAssertTrue(WakeWordMatcher.detects("toggi bagajı aç"))
        XCTAssertTrue(WakeWordMatcher.detects("toogy menzil"))
    }

    func testShortBrandLikeWordRejected() {
        XCTAssertFalse(WakeWordMatcher.detects("togg şarjı kaç"))
    }

    func testOrdinarySpeechRejected() {
        XCTAssertFalse(WakeWordMatcher.detects("arabanın şarjı kaç"))
        XCTAssertNil(WakeWordMatcher.remainder(after: "arabanın şarjı kaç"))
    }

    func testLevenshtein() {
        XCTAssertEqual(WakeWordMatcher.levenshtein("toggy", "toggy"), 0)
        XCTAssertEqual(WakeWordMatcher.levenshtein("toggy", "togg"), 1)
    }
}
