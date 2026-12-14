import XCTest
@testable import ToqdasCore

final class VehicleNarrationGuardTests: XCTestCase {
    private var facts: VehicleFacts {
        VehicleFacts(batteryPercent: 63, rangeKM: 233, isLocked: true, dataAgeSeconds: 120)
    }

    func testAcceptsNarrationUsingOnlyGivenNumbers() {
        XCTAssertTrue(VehicleNarrationGuard.accepts("Batarya yüzde 63, menzil 233 kilometre.", facts: facts))
    }

    func testRejectsFabricatedNumber() {
        XCTAssertFalse(VehicleNarrationGuard.accepts("Batarya yüzde 90, menzil 233 kilometre.", facts: facts))
    }

    func testRejectsIdentifiers() {
        XCTAssertFalse(VehicleNarrationGuard.accepts("Plaka 34 ABC 123, batarya yüzde 63.", facts: facts))
    }

    func testRejectsEmptyAndTooLong() {
        XCTAssertFalse(VehicleNarrationGuard.accepts("   ", facts: facts))
        XCTAssertFalse(VehicleNarrationGuard.accepts(String(repeating: "a", count: 1000), facts: facts))
    }
}
