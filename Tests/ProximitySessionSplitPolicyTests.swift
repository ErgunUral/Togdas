import XCTest
@testable import ToqdasCore

/// `ProximitySessionSplitPolicy`: kısa BLE kopmalarında yakınlık döngüsünün
/// korunması, uzun kopmalarda uzak taban şartının yeniden kurulması.
final class ProximitySessionSplitPolicyTests: XCTestCase {
    private let base = Date(timeIntervalSince1970: 1_791_000_000)

    func testUnknownSplitStartResetsForSafety() {
        XCTAssertTrue(ProximitySessionSplitPolicy.shouldResetCycle(splitStartedAt: nil, now: base))
    }

    func testShortSplitKeepsCycle() {
        XCTAssertFalse(ProximitySessionSplitPolicy.shouldResetCycle(
            splitStartedAt: base,
            now: base.addingTimeInterval(59)
        ))
    }

    func testJustBelowBoundaryKeepsCycle() {
        XCTAssertFalse(ProximitySessionSplitPolicy.shouldResetCycle(
            splitStartedAt: base,
            now: base.addingTimeInterval(ProximitySessionSplitPolicy.resetAfter - 0.001)
        ))
    }

    func testBoundaryResetsCycle() {
        XCTAssertTrue(ProximitySessionSplitPolicy.shouldResetCycle(
            splitStartedAt: base,
            now: base.addingTimeInterval(ProximitySessionSplitPolicy.resetAfter)
        ))
    }

    func testLongSplitResetsCycle() {
        XCTAssertTrue(ProximitySessionSplitPolicy.shouldResetCycle(
            splitStartedAt: base,
            now: base.addingTimeInterval(600)
        ))
    }

    func testClockSkewDoesNotReset() {
        // Cihaz saati geriye giderse negatif fark sıfırlama üretmez.
        XCTAssertFalse(ProximitySessionSplitPolicy.shouldResetCycle(
            splitStartedAt: base,
            now: base.addingTimeInterval(-30)
        ))
    }
}
