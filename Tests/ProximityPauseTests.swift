import XCTest
@testable import ToqdasCore

final class ProximityPauseTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    func testPausedOnlyUntilDeadline() {
        XCTAssertTrue(ProximityPause.isPaused(until: now.addingTimeInterval(60), now: now))
        XCTAssertFalse(ProximityPause.isPaused(until: now.addingTimeInterval(-1), now: now))
        XCTAssertFalse(ProximityPause.isPaused(until: nil, now: now))
    }

    func testRemainingTextFormats() {
        XCTAssertEqual(ProximityPause.remainingText(until: now.addingTimeInterval(30 * 60), now: now), "30 dk kaldı")
        XCTAssertEqual(ProximityPause.remainingText(until: now.addingTimeInterval(90 * 60), now: now), "1 sa 30 dk kaldı")
    }
}
