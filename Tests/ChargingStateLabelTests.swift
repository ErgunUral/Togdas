import XCTest
@testable import ToqdasCore

final class ChargingStateLabelTests: XCTestCase {
    func testTechnicalStandbyCodeBecomesReadableLabel() {
        XCTAssertEqual(ChargingStateLabel.text(for: "CHRGMODE_STANDBY"), "Bekleniyor")
    }

    func testKnownStatesMapToTurkish() {
        XCTAssertEqual(ChargingStateLabel.text(for: "charging"), "Şarj ediyor")
        XCTAssertEqual(ChargingStateLabel.text(for: "NotCharging"), "Şarj etmiyor")
        XCTAssertEqual(ChargingStateLabel.text(for: "Finished"), "Tamamlandı")
    }

    func testUnknownTechnicalCodeIsNotShownRaw() {
        XCTAssertEqual(ChargingStateLabel.text(for: "CHRGMODE_STA"), ChargingStateLabel.unknown)
    }

    func testMissingValueShowsDash() {
        XCTAssertEqual(ChargingStateLabel.text(for: nil), ChargingStateLabel.missing)
        XCTAssertEqual(ChargingStateLabel.text(for: "  "), ChargingStateLabel.missing)
    }
}
