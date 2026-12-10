import XCTest
@testable import ToqdasCore

final class PendingApproachTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 50_000)

    func testWaitsWhileTelemetryStaleWithinWindow() {
        let pending = PendingApproach(startedAt: t0)
        XCTAssertEqual(pending.decide(now: t0 + 30, isNear: true, telemetryAge: 40, isLocked: true), .wait)
        XCTAssertEqual(pending.decide(now: t0 + 30, isNear: true, telemetryAge: nil, isLocked: nil), .wait)
    }

    func testProceedsWhenFreshSignedStateArrivesWhileNear() {
        let pending = PendingApproach(startedAt: t0)
        XCTAssertEqual(pending.decide(now: t0 + 55, isNear: true, telemetryAge: 1, isLocked: true),
                       .proceed(isLocked: true))
        // Araç zaten açıksa karar yine verilir; açma göndermemek çağıranın işi.
        XCTAssertEqual(pending.decide(now: t0 + 55, isNear: true, telemetryAge: 1, isLocked: false),
                       .proceed(isLocked: false))
    }

    func testUnknownLockStateNeverProceeds() {
        let pending = PendingApproach(startedAt: t0)
        XCTAssertEqual(pending.decide(now: t0 + 10, isNear: true, telemetryAge: 1, isLocked: nil), .wait)
    }

    func testFreshnessBoundaryIsExclusive() {
        let pending = PendingApproach(startedAt: t0)
        XCTAssertEqual(pending.decide(now: t0 + 10, isNear: true,
                                      telemetryAge: PendingApproach.telemetryFreshness, isLocked: true), .wait)
        XCTAssertEqual(pending.decide(now: t0 + 10, isNear: true, telemetryAge: -1, isLocked: true), .wait)
    }

    func testExpiresAfterWindowWithoutFreshState() {
        let pending = PendingApproach(startedAt: t0)
        guard case .cancel = pending.decide(now: t0 + PendingApproach.window, isNear: true,
                                            telemetryAge: 70, isLocked: true) else {
            return XCTFail("90 sn sonra iptal bekleniyordu")
        }
    }

    func testCancelsWhenPhoneNoLongerNear() {
        let pending = PendingApproach(startedAt: t0)
        guard case .cancel = pending.decide(now: t0 + 5, isNear: false, telemetryAge: 1, isLocked: true) else {
            return XCTFail("Yakın değilken açma kararı verilmemeli")
        }
    }

    // MARK: - Gate: kopma kanıtı

    private let calibration = ProximityCalibration(nearSample: -60, farSample: -85)

    func testGateThresholdHelpersMatchProfileMargin() {
        let gate = ProximityGate(calibration: calibration)
        XCTAssertEqual(gate.nearThreshold, -66)
        XCTAssertEqual(gate.farThreshold, -79)
        XCTAssertTrue(gate.isNearSample(-66))
        XCTAssertFalse(gate.isNearSample(-67))
        XCTAssertTrue(gate.isFarSample(-79))
        XCTAssertFalse(gate.isFarSample(-78))
    }

    func testLinkLossFarEvidenceSatisfiesBaselineWithoutDepartureTransition() {
        var gate = ProximityGate(calibration: calibration)
        gate.requireFreshCycle()
        XCTAssertNil(gate.update(rssi: -60, now: t0))
        XCTAssertNil(gate.update(rssi: -60, now: t0 + 2))
        XCTAssertTrue(gate.isAwaitingFarBaseline)

        gate.acceptFarBaselineFromLinkLoss()
        XCTAssertFalse(gate.isAwaitingFarBaseline)
        XCTAssertEqual(gate.presence, .far)

        XCTAssertNil(gate.update(rssi: -60, now: t0 + 10))
        XCTAssertEqual(gate.update(rssi: -60, now: t0 + 12), .approached)
    }

    func testNearPresenceResetByLinkLossAllowsNewApproach() {
        var gate = ProximityGate(calibration: calibration)
        XCTAssertNil(gate.update(rssi: -60, now: t0))
        XCTAssertEqual(gate.update(rssi: -60, now: t0 + 2), .approached)
        // Kısa kopma; dönüşte presence hâlâ near ise yaklaşma üretilmez.
        XCTAssertNil(gate.update(rssi: -60, now: t0 + 4))
        XCTAssertNil(gate.update(rssi: -60, now: t0 + 6))

        gate.acceptFarBaselineFromLinkLoss()
        XCTAssertNil(gate.update(rssi: -60, now: t0 + 20))
        XCTAssertEqual(gate.update(rssi: -60, now: t0 + 22), .approached)
    }

    func testCycleGuardAllowsUnlockAfterLinkLossDepartureButOnlyOnce() {
        var cycle = ProximityCycleGuard()
        XCTAssertNotEqual(cycle.decideApproach(now: t0), .sendUnlock)
        cycle.noteDepartureConfirmed(now: t0)   // kopma uzakta
        XCTAssertEqual(cycle.decideApproach(now: t0 + 1), .sendUnlock)
        cycle.noteUnlockIssued()
        XCTAssertNotEqual(cycle.decideApproach(now: t0 + 2), .sendUnlock)
    }
}
