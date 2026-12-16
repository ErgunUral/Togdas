import XCTest
@testable import ToqdasCore

final class ProximityPlaceCalibrationTests: XCTestCase {
    private let general = ProximityCalibration(nearSample: -50, farSample: -90)
    private let home = ProximityCalibration(nearSample: -45, farSample: -80)
    private let badHome = ProximityCalibration(nearSample: -60, farSample: -65)

    func testHomeCalibrationUsedOnlyAtHome() {
        XCTAssertEqual(ProximityPlaceCalibration.select(home: home, general: general, insideHome: true), home)
        XCTAssertEqual(ProximityPlaceCalibration.select(home: home, general: general, insideHome: false), general)
        XCTAssertEqual(ProximityPlaceCalibration.select(home: home, general: general, insideHome: nil), general)
    }

    func testInvalidHomeFallsBackToGeneral() {
        XCTAssertEqual(ProximityPlaceCalibration.select(home: badHome, general: general, insideHome: true), general)
    }

    func testNoHomeCalibrationUsesGeneral() {
        XCTAssertEqual(ProximityPlaceCalibration.select(home: nil, general: general, insideHome: true), general)
    }
}
