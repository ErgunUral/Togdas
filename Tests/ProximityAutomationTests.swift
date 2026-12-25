import XCTest
@testable import ToqdasCore

final class ProximityAutomationTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 10_000)

    func testAutoOffDeadlineOnlyAcceptsValidMinuteRangeAndExpiresAtBoundary() {
        let start = Date(timeIntervalSince1970: 1_000)
        let deadline = ProximityAutoOffPolicy.deadline(startedAt: start, durationMinutes: 5)!
        XCTAssertEqual(deadline, start.addingTimeInterval(300))
        XCTAssertFalse(ProximityAutoOffPolicy.isExpired(deadline, now: deadline.addingTimeInterval(-1)))
        XCTAssertTrue(ProximityAutoOffPolicy.isExpired(deadline, now: deadline))
        XCTAssertNotNil(ProximityAutoOffPolicy.deadline(startedAt: start, durationMinutes: 1_440))
        XCTAssertNil(ProximityAutoOffPolicy.deadline(startedAt: start, durationMinutes: 0))
        XCTAssertNil(ProximityAutoOffPolicy.deadline(startedAt: start, durationMinutes: 1_441))
    }

    /// Kalibrasyon örnekleri -75/-95: orta -85. ±7 marj eşikleri -78/-92
    /// yapar; ±3 marj 6 dB'lik dar bir ölü bant bırakıyordu (2026-11-19
    /// saha kaydı: -76 yaklaşma, 5 sn sonra -84 uzaklaşma).
    func testCalibrationRequiresStrongNearFarSeparationAndAddsHysteresis() {
        let calibration = ProximityCalibration(nearSample: -75, farSample: -95)
        XCTAssertTrue(calibration.isValid)
        XCTAssertEqual(calibration.nearThreshold, -78)
        XCTAssertEqual(calibration.farThreshold, -92)

        let tooClose = ProximityCalibration(nearSample: -88, farSample: -99)
        XCTAssertFalse(tooClose.isValid)
        XCTAssertNil(tooClose.nearThreshold)
        XCTAssertNil(tooClose.farThreshold)
    }

    func testGateRequiresTwoSamplesAndHysteresisPreventsFlapping() {
        let calibration = ProximityCalibration(nearSample: -75, farSample: -95)
        var gate = ProximityGate(calibration: calibration)

        XCTAssertNil(gate.update(rssi: -76, now: t0))
        XCTAssertEqual(gate.update(rssi: -76, now: t0 + 2), .approached)
        XCTAssertEqual(gate.presence, .near)

        XCTAssertNil(gate.update(rssi: -85, now: t0 + 4)) // Hysteresis band
        XCTAssertEqual(gate.presence, .near)
        XCTAssertNil(gate.update(rssi: -85, now: t0 + 6))

        // Dört örnek + 8 sn dolmadan uzaklaşma kararı yok.
        XCTAssertNil(gate.update(rssi: -94, now: t0 + 8))
        XCTAssertNil(gate.update(rssi: -94, now: t0 + 10))
        XCTAssertNil(gate.update(rssi: -94, now: t0 + 12))
        XCTAssertNil(gate.update(rssi: -94, now: t0 + 14)) // 4 örnek, 6 sn
        XCTAssertEqual(gate.update(rssi: -94, now: t0 + 17), .departed)
        XCTAssertEqual(gate.presence, .far)
    }

    /// Tek bir zayıf örnek (ör. kapı önünde -94 dBm) uzaklaşma üretmez;
    /// örnek serisi nötr bir ölçümle kesilirse sayaç ve süre sıfırlanır.
    func testDepartureResetsWhenSamplesLeaveFarBand() {
        let calibration = ProximityCalibration(nearSample: -75, farSample: -95)
        var gate = ProximityGate(calibration: calibration)
        _ = gate.update(rssi: -76, now: t0)
        _ = gate.update(rssi: -76, now: t0 + 2)

        XCTAssertNil(gate.update(rssi: -94, now: t0 + 4))
        XCTAssertNil(gate.update(rssi: -94, now: t0 + 6))
        XCTAssertNil(gate.update(rssi: -94, now: t0 + 8))
        XCTAssertNil(gate.update(rssi: -85, now: t0 + 10)) // Nötr: sıfırla
        XCTAssertNil(gate.update(rssi: -94, now: t0 + 12))
        XCTAssertNil(gate.update(rssi: -94, now: t0 + 14))
        XCTAssertNil(gate.update(rssi: -94, now: t0 + 16))
        XCTAssertNil(gate.update(rssi: -94, now: t0 + 18)) // 4 örnek, 6 sn
        XCTAssertEqual(gate.update(rssi: -94, now: t0 + 21), .departed)
    }

    func testInitialFarStateDoesNotTriggerLockAndInvalidCalibrationNeverTransitions() {
        var gate = ProximityGate(calibration: ProximityCalibration(nearSample: -75, farSample: -95))
        XCTAssertNil(gate.update(rssi: -95, now: t0))
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 3))
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 6))
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 9))
        XCTAssertEqual(gate.presence, .far)

        var invalidGate = ProximityGate(calibration: ProximityCalibration(nearSample: -88, farSample: -99))
        XCTAssertNil(invalidGate.update(rssi: -50, now: t0))
        XCTAssertEqual(invalidGate.presence, .unknown)
    }

    func testLongSplitLockOnBaselineReportsDepartureWhenFarBaselineCompletes() {
        let calibration = ProximityCalibration(nearSample: -75, farSample: -95)
        var gate = ProximityGate(calibration: calibration)
        gate.requireFreshCycle(departureOnBaseline: true)
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 8))
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 11))
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 14))
        // Taban tamamlanınca kilitleme için ayrılma bildirilir.
        XCTAssertEqual(gate.update(rssi: -95, now: t0 + 17), .departed)
        XCTAssertFalse(gate.isAwaitingFarBaseline)
    }

    func testDefaultFreshCycleBaselineDoesNotReportDeparture() {
        let calibration = ProximityCalibration(nearSample: -75, farSample: -95)
        var gate = ProximityGate(calibration: calibration)
        gate.requireFreshCycle()
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 8))
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 11))
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 14))
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 17))
        XCTAssertFalse(gate.isAwaitingFarBaseline)
    }

    func testNewBleSessionRequiresFarBaselineBeforeNewApproachCanUnlock() {
        let calibration = ProximityCalibration(nearSample: -75, farSample: -95)
        var gate = ProximityGate(calibration: calibration)
        XCTAssertNil(gate.update(rssi: -76, now: t0))
        XCTAssertEqual(gate.update(rssi: -76, now: t0 + 2), .approached)

        gate.requireFreshCycle()
        XCTAssertTrue(gate.isAwaitingFarBaseline)
        XCTAssertNil(gate.update(rssi: -76, now: t0 + 4))
        XCTAssertNil(gate.update(rssi: -76, now: t0 + 6))
        XCTAssertEqual(gate.presence, .unknown)

        // The first fresh far readings only establish a new baseline.
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 8))
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 11))
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 14))
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 17))
        XCTAssertFalse(gate.isAwaitingFarBaseline)
        XCTAssertEqual(gate.presence, .far)

        XCTAssertNil(gate.update(rssi: -76, now: t0 + 19))
        XCTAssertEqual(gate.update(rssi: -76, now: t0 + 21), .approached)
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 23))
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 25))
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 27))
        XCTAssertNil(gate.update(rssi: -95, now: t0 + 29)) // 4 örnek, 6 sn
        XCTAssertEqual(gate.update(rssi: -95, now: t0 + 32), .departed)
    }

    func testStaleOrFutureGATTRSSIIsRejectedUsingProfileCadence() {
        let now = Date(timeIntervalSince1970: 10_000)
        // .balanced profile: window = max(2.0, 2*2.0) = 4.0sn (eski: 3.0sn)
        XCTAssertTrue(ProximityRSSIPolicy.isFresh(
            sampledAt: now.addingTimeInterval(-2.9), now: now, profile: .balanced
        ))
        // .balanced profile: 3.1sn'yi artık fresh sayar (window 4.0sn, eski 3.0snydi)
        XCTAssertTrue(ProximityRSSIPolicy.isFresh(
            sampledAt: now.addingTimeInterval(-3.1), now: now, profile: .balanced
        ))
        // .balanced profile: 0.1sn'yi hâlâ stale sayar
        XCTAssertFalse(ProximityRSSIPolicy.isFresh(
            sampledAt: now.addingTimeInterval(0.1), now: now, profile: .balanced
        ))
        // .fast profile: window = max(2.0, 1*2.0) = 2.0sn (eski: 1.5sn)
        // .fast profile: 1.6sn'yi artık fresh sayar (window 2.0sn, eski 1.5snydi)
        XCTAssertTrue(ProximityRSSIPolicy.isFresh(
            sampledAt: now.addingTimeInterval(-1.6), now: now, profile: .fast
        ))
    }

    /// Cihaz kanıtı (2026-11-16): kapı önünde tek örnek −77 dBm'e düştüğünde
    /// "uzaklaşma" üretilip dakikalar içinde 5 kilitleme akışı başladı.
    /// Uzaklaşma kararı artık dört ardışık örnek + süre ister; yaklaşma hızlı kalır.
    func testDepartureRequiresStableSamplesEvenOnAggressiveProfile() {
        let calibration = ProximityCalibration(nearSample: -65, farSample: -85)
        var gate = ProximityGate(calibration: calibration, profile: .aggressive)
        XCTAssertEqual(gate.update(rssi: -45, now: t0), .approached) // yaklaşma: tek örnek yeter
        XCTAssertNil(gate.update(rssi: -88, now: t0 + 2)) // tek uzak örnek: karar yok
        XCTAssertNil(gate.update(rssi: -88, now: t0 + 4))
        XCTAssertNil(gate.update(rssi: -88, now: t0 + 6))
        XCTAssertEqual(gate.update(rssi: -88, now: t0 + 8), .departed)
    }

    func testProfilesExposeDifferentLatencyAndFilteringPolicies() {
        XCTAssertEqual(ProximityProfile.balanced.requiredSamples, 2)
        XCTAssertEqual(ProximityProfile.fast.requiredSamples, 1)
        XCTAssertEqual(ProximityProfile.aggressive.requiredSamples, 1)
        for profile in ProximityProfile.allCases {
            XCTAssertEqual(profile.departureRequiredSamples, 4)
        }
        XCTAssertEqual(ProximityProfile.fast.pollInterval, 1)
        XCTAssertEqual(ProximityProfile.balanced.pollInterval, 2)
        XCTAssertEqual(ProximityProfile.balanced.departureDwell, 8)

        let calibration = ProximityCalibration(nearSample: -75, farSample: -95)
        var fast = ProximityGate(calibration: calibration, profile: .fast)
        XCTAssertEqual(fast.update(rssi: -80, now: t0), .approached)

        var predictive = ProximityGate(calibration: calibration, profile: .predictive)
        XCTAssertNil(predictive.update(rssi: -90, now: t0))
        XCTAssertNil(predictive.update(rssi: -85, now: t0 + 2))
        XCTAssertNil(predictive.update(rssi: -76, now: t0 + 4))
        XCTAssertEqual(predictive.update(rssi: -76, now: t0 + 6), .approached)

        var kalman = ProximityGate(calibration: calibration, profile: .kalman)
        XCTAssertNil(kalman.update(rssi: -90, now: t0))
        XCTAssertNil(kalman.update(rssi: -75, now: t0 + 2))
        XCTAssertNil(kalman.update(rssi: -75, now: t0 + 4))
        XCTAssertNil(kalman.update(rssi: -75, now: t0 + 6))
        XCTAssertEqual(kalman.update(rssi: -75, now: t0 + 8), .approached)
    }

    func testAutoUnlockReverifyPolicyOnlyRetriesOnceWhenStillNearAndLocked() {
        XCTAssertFalse(AutoUnlockReverifyPolicy.shouldReverify(
            elapsed: 31, isLocked: true, isNear: true, attempts: 0
        ))
        XCTAssertFalse(AutoUnlockReverifyPolicy.shouldReverify(
            elapsed: 32, isLocked: false, isNear: true, attempts: 0
        ))
        XCTAssertFalse(AutoUnlockReverifyPolicy.shouldReverify(
            elapsed: 32, isLocked: true, isNear: false, attempts: 0
        ))
        XCTAssertTrue(AutoUnlockReverifyPolicy.shouldReverify(
            elapsed: 32, isLocked: true, isNear: true, attempts: 0
        ))
        XCTAssertFalse(AutoUnlockReverifyPolicy.shouldReverify(
            elapsed: 40, isLocked: true, isNear: true, attempts: 1
        ))
    }

    func testAutoUnlockGraceSuppressesDepartureLockForNinetySeconds() {
        XCTAssertTrue(AutoUnlockReverifyPolicy.allowsAutoLock(elapsedSinceAutoUnlock: nil))
        XCTAssertFalse(AutoUnlockReverifyPolicy.allowsAutoLock(elapsedSinceAutoUnlock: 5))
        XCTAssertFalse(AutoUnlockReverifyPolicy.allowsAutoLock(elapsedSinceAutoUnlock: 89))
        XCTAssertTrue(AutoUnlockReverifyPolicy.allowsAutoLock(elapsedSinceAutoUnlock: 90))
    }

    func testGraceRemainingWaitsForTheRestOfNinetySeconds() {
        XCTAssertEqual(AutoUnlockReverifyPolicy.remainingGrace(elapsedSinceAutoUnlock: 30), 60)
        XCTAssertEqual(AutoUnlockReverifyPolicy.remainingGrace(elapsedSinceAutoUnlock: 90), 0)
        XCTAssertEqual(AutoUnlockReverifyPolicy.remainingGrace(elapsedSinceAutoUnlock: 200), 0)
        XCTAssertEqual(AutoUnlockReverifyPolicy.remainingGrace(elapsedSinceAutoUnlock: nil), 0)
    }
}
