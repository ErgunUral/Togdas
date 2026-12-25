import XCTest
@testable import ToqdasCore

final class ComplicationPresentationTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_000_000)

    private func snap(locked: Bool? = true, age: TimeInterval = 12, battery: Double? = 78,
                      range: Double? = 365, aux: Double? = 84, name: String = "T10X",
                      chargingActive: Bool? = nil, target: Int? = nil,
                      vin: String = "NLT1234567890ABCD") -> WatchSnapshot {
        WatchSnapshot(vin: vin, vehicleName: name, locked: locked, doorCount: 4, openDoors: 0,
                      trunkAjar: false, powerState: 0, ready: true, bleState: "ready",
                      updatedAt: now.timeIntervalSince1970 - age, telemetryAge: 5,
                      batteryPercent: battery, rangeKM: range, outsideTemperatureC: nil,
                      auxiliaryBatteryPercent: aux,
                      chargingActive: chargingActive, chargingTargetPercent: target)
    }

    func testFreshLockedShowsValuesAndNoStatus() {
        let p = ComplicationPresentation.make(snapshot: snap(), now: now)
        XCTAssertTrue(p.hasData)
        XCTAssertFalse(p.isStale)
        XCTAssertEqual(p.lockText, "Kilitli")
        XCTAssertEqual(p.lockTone, .positive)
        XCTAssertFalse(p.isLastKnown)
        XCTAssertEqual(p.statusText, "")
        XCTAssertEqual(p.summaryText, "%78 · 365 km")
        XCTAssertEqual(p.inlineText, "T10X · Kilitli · %78")
    }

    func testStaleKeepsLastKnownLockWithAgeLabel() {
        let p = ComplicationPresentation.make(snapshot: snap(age: 3_601), now: now)
        XCTAssertTrue(p.isStale)
        XCTAssertEqual(p.lockText, "Kilitli")
        XCTAssertTrue(p.isLastKnown)
        XCTAssertEqual(p.lockTone, .warning)
        XCTAssertEqual(p.statusText, "Eski veri · 1 sa")
        XCTAssertEqual(p.inlineText, "T10X · Eski veri · 1 sa")
    }

    func testStaleBoundaryIsExactlyOneHour() {
        XCTAssertFalse(ComplicationPresentation.make(snapshot: snap(age: 3_600), now: now).isStale)
        XCTAssertTrue(ComplicationPresentation.make(snapshot: snap(age: 3_601), now: now).isStale)
    }

    func testStaleAtIsUpdatedPlusOneHour() {
        let p = ComplicationPresentation.make(snapshot: snap(age: 100), now: now)
        XCTAssertEqual(p.staleAt, now.addingTimeInterval(-100 + WatchSnapshot.staleAfter))
    }

    func testNoSnapshotIsInformationMissingNeverZero() {
        let p = ComplicationPresentation.make(snapshot: nil, now: now)
        XCTAssertFalse(p.hasData)
        XCTAssertEqual(p.lockText, "—")
        XCTAssertEqual(p.lockTone, .neutral)
        XCTAssertEqual(p.statusText, "Bilgi yok")
        XCTAssertEqual(p.summaryText, "— · —")
        XCTAssertNil(p.ring(.battery).fraction)
        XCTAssertEqual(p.ring(.battery).valueText, "—")
        XCTAssertNil(p.staleAt)
    }

    func testUnknownLockIsNeutralNotError() {
        let p = ComplicationPresentation.make(snapshot: snap(locked: nil), now: now)
        XCTAssertEqual(p.lockText, "Bilinmiyor")
        XCTAssertEqual(p.lockTone, .neutral)
        XCTAssertFalse(p.isLastKnown)
    }

    func testMissingValuesAreDashesAndEmptyRings() {
        let p = ComplicationPresentation.make(snapshot: snap(battery: nil, range: nil, aux: nil), now: now)
        XCTAssertEqual(p.summaryText, "— · —")
        XCTAssertEqual(p.inlineText, "T10X · Kilitli · —")
        XCTAssertNil(p.ring(.battery).fraction)
        XCTAssertNil(p.ring(.auxiliary).fraction)
        XCTAssertEqual(p.ring(.auxiliary).valueText, "—")
        XCTAssertEqual(p.ring(.range).valueText, "—")
        XCTAssertEqual(p.ring(.auxiliary).tone, .neutral)
    }

    func testRealZeroIsPreservedAsInformation() {
        let p = ComplicationPresentation.make(snapshot: snap(battery: 0, aux: 0), now: now)
        XCTAssertEqual(p.ring(.battery).fraction, 0)
        XCTAssertEqual(p.ring(.battery).valueText, "%0")
        XCTAssertEqual(p.ring(.battery).tone, .negative)
        XCTAssertEqual(p.ring(.auxiliary).valueText, "%0")
        XCTAssertEqual(p.ring(.auxiliary).tone, .negative)
    }

    func testAuxiliaryToneFollowsPolicyThresholds() {
        XCTAssertEqual(ComplicationPresentation.make(snapshot: snap(aux: 22), now: now).ring(.auxiliary).tone, .negative)
        XCTAssertEqual(ComplicationPresentation.make(snapshot: snap(aux: 38), now: now).ring(.auxiliary).tone, .warning)
        XCTAssertEqual(ComplicationPresentation.make(snapshot: snap(aux: 84), now: now).ring(.auxiliary).tone, .positive)
    }

    func testChargingShowsTarget() {
        let p = ComplicationPresentation.make(snapshot: snap(battery: 64, chargingActive: true, target: 80), now: now)
        XCTAssertTrue(p.isCharging)
        XCTAssertEqual(p.statusText, "Şarjda %64 → %80")
        XCTAssertEqual(p.inlineText, "T10X · Şarjda %64 → %80")
        XCTAssertEqual(p.ring(.battery).label, "Şarj")
    }

    func testChargingStateStringDetection() {
        XCTAssertTrue(ComplicationPresentation.isCharging(active: nil, state: "CHARGING"))
        XCTAssertFalse(ComplicationPresentation.isCharging(active: nil, state: "NOT_CHARGING"))
        XCTAssertFalse(ComplicationPresentation.isCharging(active: nil, state: "charge_complete"))
        XCTAssertFalse(ComplicationPresentation.isCharging(active: false, state: nil))
    }

    func testAgeTextBuckets() {
        XCTAssertEqual(ComplicationPresentation.ageText(from: now.addingTimeInterval(-30), now: now), "az önce")
        XCTAssertEqual(ComplicationPresentation.ageText(from: now.addingTimeInterval(-720), now: now), "12 dk")
        XCTAssertEqual(ComplicationPresentation.ageText(from: now.addingTimeInterval(-7_300), now: now), "2 sa")
        XCTAssertEqual(ComplicationPresentation.ageText(from: now.addingTimeInterval(-200_000), now: now), "2 gün")
        XCTAssertEqual(ComplicationPresentation.ageText(from: now.addingTimeInterval(60), now: now), "az önce")
    }

    func testNoTextEverContainsVin() {
        let vin = "NLT1234567890ABCD"
        for age in [12.0, 4_000.0] {
            let p = ComplicationPresentation.make(snapshot: snap(age: age, vin: vin), now: now)
            for text in [p.lockText, p.statusText, p.summaryText, p.inlineText,
                         p.ring(.battery).valueText, p.ring(.auxiliary).valueText, p.ring(.range).valueText] {
                XCTAssertFalse(text.contains(vin), text)
            }
        }
    }

    func testChargingShowsWhileSnapshotIsFresh() {
        let p = ComplicationPresentation.make(
            snapshot: snap(age: 60, chargingActive: true, target: 80), now: now)
        XCTAssertTrue(p.isCharging)
    }

    func testChargingClearsWhenSnapshotIsOlderThanFifteenMinutes() {
        // Bitiş telemetrisi gelmediyse "şarj" sonsuza kadar kalmamalı.
        let p = ComplicationPresentation.make(
            snapshot: snap(age: 16 * 60, chargingActive: true, target: 80), now: now)
        XCTAssertFalse(p.isCharging)
        XCTAssertEqual(p.ring(.battery).label, "Batarya")
    }

    func testEmptyVehicleNameFallsBackToBrandlessName() {
        let p = ComplicationPresentation.make(snapshot: snap(name: ""), now: now)
        XCTAssertEqual(p.inlineText, "Toqdas · Kilitli · %78")
    }
}
