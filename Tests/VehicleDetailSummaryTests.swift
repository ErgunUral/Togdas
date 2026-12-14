import XCTest
@testable import ToqdasCore

final class VehicleDetailSummaryTests: XCTestCase {
    private var full: VehicleFacts {
        VehicleFacts(batteryPercent: 63, rangeKM: 233, charging: "şarjda, %70", isLocked: true,
                     openDoorCount: 0, trunkOpen: false,
                     tires: [VehicleTire(position: "ön sol", pressurePSI: 38)],
                     outsideTemperatureC: 12.5, odometerKM: 15230, auxiliaryBatteryPercent: 81,
                     climateOn: true, climateTargetC: 22, dataAgeSeconds: 120)
    }

    func testFullFactsAreDescribed() {
        let text = VehicleDetailSummary.text(full)
        XCTAssertTrue(text.contains("Batarya: yüzde 63."))
        XCTAssertTrue(text.contains("Kilit: kilitli."))
        XCTAssertTrue(text.contains("Klima: açık, hedef 22,0 derece."))
        XCTAssertTrue(text.contains("Son veri 2 dakika önce."))
        XCTAssertFalse(text.contains("Eksik bilgiler"))
    }

    func testMissingValuesAreMarkedUnknownNotInvented() {
        let text = VehicleDetailSummary.text(VehicleFacts())
        XCTAssertTrue(text.contains("Batarya: bilinmiyor."))
        XCTAssertTrue(text.contains("Eksik bilgiler:"))
        XCTAssertTrue(text.contains("Lastikler"))
    }

    func testModelPromptHasNoIdentifiers() {
        let prompt = VehicleDetailSummary.modelPrompt(full)
        XCTAssertFalse(prompt.contains("VIN"))
        XCTAssertFalse(prompt.contains("plaka"))
        XCTAssertEqual(prompt.split(separator: "\n").count, VehicleDetailSummary.lines(full).count)
    }

    func testDetailQueryDetection() {
        XCTAssertTrue(AssistantDetailQuery.isDetailQuery("aracın durumunu detaylı anlat"))
        XCTAssertTrue(AssistantDetailQuery.isDetailQuery("tüm bilgileri söyle"))
        XCTAssertFalse(AssistantDetailQuery.isDetailQuery("arabanın şarjı kaç"))
    }
}
