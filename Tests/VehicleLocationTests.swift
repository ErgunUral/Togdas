import XCTest
@testable import ToqdasCore

final class VehicleLocationTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    func testValidCoordinateIsAccepted() {
        let loc = VehicleLocation.make(latitude: 39.92, longitude: 32.85, updatedAt: now)
        XCTAssertEqual(loc?.latitude, 39.92)
    }

    func testInvalidCoordinatesAreRejectedNeverFaked() {
        XCTAssertNil(VehicleLocation.make(latitude: nil, longitude: 32.8, updatedAt: now))
        XCTAssertNil(VehicleLocation.make(latitude: 0, longitude: 0, updatedAt: now), "0,0 = bilgi yok")
        XCTAssertNil(VehicleLocation.make(latitude: 91, longitude: 30, updatedAt: now))
        XCTAssertNil(VehicleLocation.make(latitude: 39, longitude: .nan, updatedAt: now))
        XCTAssertNotNil(VehicleLocation.make(latitude: 0, longitude: 30, updatedAt: now), "tek eksen 0 geçerli")
    }

    func testAgeAndStaleCaption() {
        let fresh = VehicleLocation.make(latitude: 39, longitude: 32, updatedAt: now.addingTimeInterval(-720))!
        XCTAssertEqual(fresh.caption(now: now), "Bulut konumu · 12 dk önce")
        let old = VehicleLocation.make(latitude: 39, longitude: 32, updatedAt: now.addingTimeInterval(-200_000))!
        XCTAssertEqual(old.caption(now: now), "Bulut konumu · 2 gün önce · eski olabilir")
        let unknown = VehicleLocation.make(latitude: 39, longitude: 32, updatedAt: nil)!
        XCTAssertEqual(unknown.caption(now: now), "Bulut konumu · zamanı bilinmiyor · eski olabilir")
    }
}
