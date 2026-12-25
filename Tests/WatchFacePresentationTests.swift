import XCTest
@testable import ToqdasCore

/// `WatchFacePresentation`: kadran sunum kararı (stale/fresh, kilit metni/renk,
/// şarj algısı, metrik biçimlendirme).
final class WatchFacePresentationTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func snapshot(locked: Bool? = true, battery: Double? = 64,
                          charging: Bool? = false, chargingState: String? = nil,
                          chargingTarget: Int? = nil, age: TimeInterval = 10,
                          trunkAjar: Bool? = false, powerState: Int? = 1) -> WatchSnapshot {
        WatchSnapshot(vin: "VIN123", vehicleName: "Toqdas", locked: locked,
                      doorCount: 4, openDoors: 0, trunkAjar: trunkAjar,
                      powerState: powerState, ready: true, bleState: "ready",
                      updatedAt: now.timeIntervalSince1970,
                      telemetryAge: age,
                      batteryPercent: battery, rangeKM: 312,
                      outsideTemperatureC: 18, insideTemperatureC: 21,
                      auxiliaryBatteryPercent: 78, odometerKM: 12345,
                      chargingState: chargingState,
                      chargingActive: charging,
                      chargingTargetPercent: chargingTarget,
                      chargingStartedAt: charging == true ? now.timeIntervalSince1970 - 600 : nil)
    }

    // MARK: - Fresh/stale

    func testFreshSnapshotShowsLockText() {
        let p = WatchFacePresentation.make(snapshot: snapshot(locked: true), now: now)
        XCTAssertFalse(p.isStale)
        XCTAssertEqual(p.lockText, "Kilitli")
        XCTAssertEqual(p.lockIcon, "lock.fill")
        XCTAssertEqual(p.lockColor, .green)
        XCTAssertEqual(p.closeHint, "dokun, kapat")
    }

    func testUnlockedShowsOpen() {
        let p = WatchFacePresentation.make(snapshot: snapshot(locked: false), now: now)
        XCTAssertFalse(p.isStale)
        XCTAssertEqual(p.lockText, "Kilit açık")
        XCTAssertEqual(p.lockIcon, "lock.open.fill")
        XCTAssertEqual(p.lockColor, .orange)
    }

    func testUnknownLockShowsUnknown() {
        let p = WatchFacePresentation.make(snapshot: snapshot(locked: nil), now: now)
        XCTAssertFalse(p.isStale)
        XCTAssertEqual(p.lockText, "Kilit bilinmiyor")
        XCTAssertEqual(p.lockIcon, "questionmark.circle")
        XCTAssertEqual(p.lockColor, .secondary)
    }

    func testStaleSnapshotShowsStale() {
        let p = WatchFacePresentation.make(snapshot: snapshot(age: 120), now: now)
        XCTAssertTrue(p.isStale)
        XCTAssertEqual(p.lockText, "Eski veri")
        XCTAssertEqual(p.lockIcon, "exclamationmark.triangle.fill")
        XCTAssertEqual(p.lockColor, .orange)
        XCTAssertEqual(p.closeHint, "ESKİ VERİ · dokun, kapat")
    }

    func testMissingSnapshotIsStale() {
        let p = WatchFacePresentation.make(snapshot: nil, now: now)
        XCTAssertTrue(p.isStale)
        XCTAssertEqual(p.lockText, "Eski veri")
    }

    func testBoundaryAge45IsStale() {
        let p = WatchFacePresentation.make(snapshot: snapshot(age: 45), now: now)
        XCTAssertTrue(p.isStale)
    }

    func testBoundaryAge44IsFresh() {
        let p = WatchFacePresentation.make(snapshot: snapshot(age: 44), now: now)
        XCTAssertFalse(p.isStale)
    }

    // MARK: - Charging

    func testChargingActiveShowsBand() {
        let p = WatchFacePresentation.make(snapshot: snapshot(charging: true, chargingTarget: 80), now: now)
        XCTAssertTrue(p.isCharging)
        XCTAssertNotNil(p.chargingBandText)
        XCTAssertTrue(p.chargingBandText!.contains("Şarj sürüyor"))
        XCTAssertTrue(p.chargingBandText!.contains("hedef %80"))
    }

    func testChargingStateStringDetection() {
        let p = WatchFacePresentation.make(snapshot: snapshot(charging: nil, chargingState: "Charging"), now: now)
        XCTAssertTrue(p.isCharging)
    }

    func testCompletedChargingNotCharging() {
        let p = WatchFacePresentation.make(snapshot: snapshot(charging: nil, chargingState: "NotCharging"), now: now)
        XCTAssertFalse(p.isCharging)
        XCTAssertNil(p.chargingBandText)
    }

    func testChargingFinishedStateNotCharging() {
        let p = WatchFacePresentation.make(snapshot: snapshot(charging: nil, chargingState: "ChargingFinished"), now: now)
        XCTAssertFalse(p.isCharging)
    }

    func testChargingCompleteStateNotCharging() {
        let p = WatchFacePresentation.make(snapshot: snapshot(charging: nil, chargingState: "Complete"), now: now)
        XCTAssertFalse(p.isCharging)
    }

    func testChargingScheduleStateNotCharging() {
        let p = WatchFacePresentation.make(snapshot: snapshot(charging: nil, chargingState: "Scheduled"), now: now)
        XCTAssertFalse(p.isCharging)
    }

    func testNoChargingStateNoBand() {
        let p = WatchFacePresentation.make(snapshot: snapshot(charging: nil, chargingState: nil), now: now)
        XCTAssertFalse(p.isCharging)
        XCTAssertNil(p.chargingBandText)
    }

    func testChargingBandNoTarget() {
        let p = WatchFacePresentation.make(snapshot: snapshot(charging: true, chargingTarget: nil), now: now)
        XCTAssertTrue(p.isCharging)
        XCTAssertNotNil(p.chargingBandText)
        XCTAssertTrue(p.chargingBandText!.contains("Şarj sürüyor"))
        XCTAssertFalse(p.chargingBandText!.contains("hedef"))
    }

    // MARK: - Metric formatting

    func testMetricFormatting() {
        XCTAssertEqual(WatchFacePresentation.percentText(64.0), "%64")
        XCTAssertEqual(WatchFacePresentation.percentText(nil), "—")
        XCTAssertEqual(WatchFacePresentation.temperatureText(21.5), "22°")
        XCTAssertEqual(WatchFacePresentation.temperatureText(nil), "—")
        XCTAssertEqual(WatchFacePresentation.rangeText(312.0), "312 km")
        XCTAssertEqual(WatchFacePresentation.rangeText(nil), "—")
    }

    func testMetricFormattingEdgeCases() {
        XCTAssertEqual(WatchFacePresentation.percentText(0), "%0")
        XCTAssertEqual(WatchFacePresentation.percentText(100), "%100")
        XCTAssertEqual(WatchFacePresentation.temperatureText(0), "0°")
        XCTAssertEqual(WatchFacePresentation.rangeText(0), "0 km")
    }

    // MARK: - Equatable

    func testEquatable() {
        let p1 = WatchFacePresentation.make(snapshot: snapshot(locked: true), now: now)
        let p2 = WatchFacePresentation.make(snapshot: snapshot(locked: true), now: now)
        XCTAssertEqual(p1, p2)
    }

    func testNotEqualWhenLockDiffers() {
        let p1 = WatchFacePresentation.make(snapshot: snapshot(locked: true), now: now)
        let p2 = WatchFacePresentation.make(snapshot: snapshot(locked: false), now: now)
        XCTAssertNotEqual(p1, p2)
    }

    func testNotEqualWhenStaleDiffers() {
        let p1 = WatchFacePresentation.make(snapshot: snapshot(age: 10), now: now)
        let p2 = WatchFacePresentation.make(snapshot: snapshot(age: 120), now: now)
        XCTAssertNotEqual(p1, p2)
    }
}