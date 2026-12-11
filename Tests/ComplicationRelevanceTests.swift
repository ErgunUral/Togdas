import XCTest
@testable import ToqdasCore

final class ComplicationRelevanceTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_900_000_000)

    private func snap(age: TimeInterval = 10, openDoors: Int = 0, trunk: Bool? = false,
                      charging: Bool? = nil, aux: Double? = 80, ready: Bool = false) -> WatchSnapshot {
        WatchSnapshot(vin: "", vehicleName: "T", locked: true, doorCount: 4, openDoors: openDoors,
                      trunkAjar: trunk, powerState: 0, ready: ready, bleState: "",
                      updatedAt: now.timeIntervalSince1970 - age, telemetryAge: 1,
                      batteryPercent: 60, rangeKM: 200, outsideTemperatureC: 5,
                      auxiliaryBatteryPercent: aux, chargingActive: charging)
    }

    private func score(_ s: WatchSnapshot?) -> Float { ComplicationRelevance.value(snapshot: s, now: now).score }

    func testPriorityOrder() {
        XCTAssertEqual(score(snap(openDoors: 1, charging: true, ready: true)), 100)
        XCTAssertEqual(score(snap(trunk: true)), 100)
        XCTAssertEqual(score(snap(charging: true, ready: true)), 80)
        XCTAssertEqual(score(snap(aux: 20, ready: true)), 60)
        XCTAssertEqual(score(snap(ready: true)), 50)
        XCTAssertEqual(score(snap()), 0)
    }

    func testStaleOrMissingDataNeverSurfaces() {
        XCTAssertEqual(score(nil), 0)
        XCTAssertEqual(score(snap(age: 4_000, openDoors: 2)), 0)
    }

    func testDurations() {
        XCTAssertEqual(ComplicationRelevance.value(snapshot: snap(ready: true), now: now).duration, 600)
        XCTAssertEqual(ComplicationRelevance.value(snapshot: snap(charging: true), now: now).duration, 3_600)
    }
}
