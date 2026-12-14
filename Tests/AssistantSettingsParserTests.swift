import XCTest
@testable import ToqdasCore

final class AssistantSettingsParserTests: XCTestCase {
    func testTariffFromSpeech() {
        XCTAssertEqual(AssistantSettingsParser.parse("gece tarifem 22 ile 6 arası kilovatı 4,20"),
                       .tariff(startHour: 22, endHour: 6, pricePerKWh: 4.2))
    }

    func testChargerPower() {
        XCTAssertEqual(AssistantSettingsParser.parse("şarj gücüm 7,4 kilovat"), .chargerKW(7.4))
    }

    func testBatteryCapacity() {
        XCTAssertEqual(AssistantSettingsParser.parse("batarya kapasitem 60 kilovat saat"), .capacityKWh(60))
    }

    func testNonSettingsReturnNil() {
        XCTAssertNil(AssistantSettingsParser.parse("arabanın şarjı kaç"))
        XCTAssertNil(AssistantSettingsParser.parse("gece tarifem 22 ile"))
    }
}
