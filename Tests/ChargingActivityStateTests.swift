import XCTest
@testable import ToqdasCore

final class ChargingActivityStateTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 1_900_000_000)
    private let utc = TimeZone(identifier: "UTC")!

    func testFinishEstimateFromMeasuredRate() {
        let s = ChargingActivityState.make(percent: 64, target: 80, ratePerMinute: 0.4, updatedAt: t0)!
        XCTAssertEqual(s.finishAt, t0.addingTimeInterval(40 * 60))
        XCTAssertEqual(s.finishText(timeZone: utc), "~\(ChargingActivityState.clock(t0 + 2_400, timeZone: utc))'ta %80")
        XCTAssertEqual(s.fraction, 0.8, accuracy: 0.001)
    }

    func testNoRateOrNoTargetMeansNoEstimate() {
        XCTAssertNil(ChargingActivityState.make(percent: 64, target: 80, ratePerMinute: nil, updatedAt: t0)?.finishAt)
        XCTAssertNil(ChargingActivityState.make(percent: 64, target: 80, ratePerMinute: 0.01, updatedAt: t0)?.finishAt)
        let noTarget = ChargingActivityState.make(percent: 64, target: nil, ratePerMinute: 0.4, updatedAt: t0)!
        XCTAssertNil(noTarget.finishAt)
        XCTAssertEqual(noTarget.finishText(), "Bitiş tahmini yok")
        XCTAssertEqual(noTarget.fraction, 0.64, accuracy: 0.001)
    }

    func testReachedTargetAndMissingPercent() {
        let s = ChargingActivityState.make(percent: 81, target: 80, ratePerMinute: 0.4, updatedAt: t0)!
        XCTAssertTrue(s.reachedTarget)
        XCTAssertEqual(s.finishText(), "Hedefe ulaşıldı")
        XCTAssertEqual(s.fraction, 1)
        XCTAssertNil(ChargingActivityState.make(percent: nil, target: 80, ratePerMinute: 0.4, updatedAt: t0),
                     "yüzde yoksa kart açılmaz")
    }

    func testStaleDateAndLifecycle() {
        let s = ChargingActivityState.make(percent: 50, target: nil, ratePerMinute: nil, updatedAt: t0)!
        XCTAssertEqual(s.staleDate(), t0 + 900)
        XCTAssertEqual(ChargingActivityAction.decide(charging: true, hasState: true, hasActivity: false), .start)
        XCTAssertEqual(ChargingActivityAction.decide(charging: true, hasState: true, hasActivity: true), .update)
        XCTAssertEqual(ChargingActivityAction.decide(charging: false, hasState: true, hasActivity: true), .end)
        XCTAssertEqual(ChargingActivityAction.decide(charging: true, hasState: false, hasActivity: true), .end)
        XCTAssertEqual(ChargingActivityAction.decide(charging: false, hasState: false, hasActivity: false), .none)
    }
}
