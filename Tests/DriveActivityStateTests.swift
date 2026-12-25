import XCTest
@testable import ToqdasCore

final class DriveActivityStateTests: XCTestCase {
    func testUsedPointsIsStartMinusCurrent() {
        let s = DriveActivityState(km: 27.3, startPercent: 81, percent: 71, updatedAt: Date())
        XCTAssertEqual(s.usedPoints, 10)
        XCTAssertEqual(s.kmText, "27,3 km")
    }

    func testUsedPointsNilWhenChargedAboveStart() {
        let s = DriveActivityState(km: 5, startPercent: 60, percent: 90, updatedAt: Date())
        XCTAssertNil(s.usedPoints)
    }

    func testUsedPointsNilWithoutValues() {
        let s = DriveActivityState(km: 0, startPercent: nil, percent: 71, updatedAt: Date())
        XCTAssertNil(s.usedPoints)
    }

    func testTodayKeyMatchesStoredDayFormat() {
        var c = DateComponents(); c.year = 2026; c.month = 12; c.day = 23; c.hour = 12
        let date = Calendar(identifier: .gregorian).date(from: c)!
        XCTAssertEqual(DriveActivityState.todayKey(date), "2026-12-23")
    }
}
