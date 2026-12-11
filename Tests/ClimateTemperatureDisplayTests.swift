import XCTest
@testable import ToqdasCore

final class ClimateTemperatureDisplayTests: XCTestCase {
    func testVehicleValueIsShownNotTheSavedPreference() {
        // Trumore 24 °C ile açtı, Toqdas'ta kayıtlı tercih 27 °C.
        XCTAssertEqual(ClimateTemperatureDisplay.note(active: true, reported: 24, selected: 27),
                       "Klima açık · araçta 24,0°C · seçili hedef 27,0°C (uygulanmadı).")
    }

    func testSameValueHasNoExtraNote() {
        XCTAssertEqual(ClimateTemperatureDisplay.note(active: true, reported: 22, selected: 22.1),
                       "Klima açık · araçta 22,0°C.")
    }

    func testMissingOrInvalidVehicleValueIsHonest() {
        XCTAssertEqual(ClimateTemperatureDisplay.note(active: true, reported: nil, selected: 27),
                       "Klima açık · araç sıcaklığı bildirmedi.")
        XCTAssertNil(ClimateTemperatureDisplay.validReported(0), "0 °C geçersiz okuma; uydurulmaz")
        XCTAssertNil(ClimateTemperatureDisplay.validReported(.nan))
        XCTAssertEqual(ClimateTemperatureDisplay.validReported(16), 16)
    }

    func testOffIgnoresTemperatures() {
        XCTAssertEqual(ClimateTemperatureDisplay.note(active: false, reported: 24, selected: 27), "Klima kapalı.")
        XCTAssertFalse(ClimateTemperatureDisplay.differs(reported: nil, selected: 27))
    }
}
