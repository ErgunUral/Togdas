import XCTest
@testable import ToqdasCore

final class ParkReminderPolicyTests: XCTestCase {
    func testIsParkedRequiresLockedNotChargingStandby() {
        XCTAssertTrue(ParkReminderPolicy.isParked(locked: true, charging: false, powerState: 2))
        XCTAssertFalse(ParkReminderPolicy.isParked(locked: false, charging: false, powerState: 2))
        XCTAssertFalse(ParkReminderPolicy.isParked(locked: true, charging: true, powerState: 2))
        XCTAssertFalse(ParkReminderPolicy.isParked(locked: true, charging: false, powerState: 3))
        XCTAssertFalse(ParkReminderPolicy.isParked(locked: true, charging: false, powerState: nil))
        XCTAssertFalse(ParkReminderPolicy.isParked(locked: nil, charging: false, powerState: 2))
    }

    func testSessionKeyIncludesVinAndStart() {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        XCTAssertEqual(
            ParkReminderPolicy.sessionKey(vin: "V1", startedAt: date),
            "toqdas.parkreminder.session.V1.1700000000"
        )
    }

    func testClampedHours() {
        XCTAssertEqual(ParkReminderPolicy.clampedHours(2), 2)
        XCTAssertEqual(ParkReminderPolicy.clampedHours(4), 4)
        XCTAssertEqual(ParkReminderPolicy.clampedHours(6), 6)
        XCTAssertEqual(ParkReminderPolicy.clampedHours(3), 4)
        XCTAssertEqual(ParkReminderPolicy.clampedHours(0), 4)
    }
}