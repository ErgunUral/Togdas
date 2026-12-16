import XCTest
@testable import ToqdasCore

final class ProximityLocationPolicyTests: XCTestCase {
    func testUnrestrictedAlwaysAllows() {
        XCTAssertTrue(ProximityLocationPolicy.allows(restrictToHome: false, geofenceEnabled: false, insideHome: nil))
        XCTAssertTrue(ProximityLocationPolicy.allows(restrictToHome: false, geofenceEnabled: true, insideHome: false))
    }

    func testRestrictedAllowsOnlyInsideHome() {
        XCTAssertTrue(ProximityLocationPolicy.allows(restrictToHome: true, geofenceEnabled: true, insideHome: true))
        XCTAssertFalse(ProximityLocationPolicy.allows(restrictToHome: true, geofenceEnabled: true, insideHome: false))
    }

    func testRestrictedFailsSafeWhenUnknownOrDisabled() {
        XCTAssertFalse(ProximityLocationPolicy.allows(restrictToHome: true, geofenceEnabled: true, insideHome: nil))
        XCTAssertFalse(ProximityLocationPolicy.allows(restrictToHome: true, geofenceEnabled: false, insideHome: true))
    }
}
