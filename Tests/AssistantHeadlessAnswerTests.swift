import XCTest
@testable import ToqdasCore

final class AssistantHeadlessAnswerTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func data(savedMinutesAgo: Double) -> HeadlessVehicleData {
        HeadlessVehicleData(batteryPercent: 54, rangeKM: 194, locked: true,
                            auxiliaryBatteryPercent: 81, savedAt: now.addingTimeInterval(-savedMinutesAgo * 60))
    }

    func testStatusUsesSavedDataAndSaysItsAge() {
        let text = AssistantHeadlessAnswer.text(for: "arabanın şarjı kaç", data: data(savedMinutesAgo: 15), now: now)
        XCTAssertTrue(text.contains("Batarya yüzde 54"))
        XCTAssertTrue(text.contains("15 dakika önce kaydedildi"))
    }

    func testNoDataAsksToOpenApp() {
        let text = AssistantHeadlessAnswer.text(for: "arabanın şarjı kaç", data: nil, now: now)
        XCTAssertTrue(text.contains("Toqdas'ı açıp"))
    }

    func testCommandIsNeverExecutedHeadless() {
        let text = AssistantHeadlessAnswer.text(for: "arabayı kilitle", data: data(savedMinutesAgo: 1), now: now)
        XCTAssertTrue(text.contains("Komutlar Siri'den çalıştırılmaz"))
    }

    func testFreshDataSaysRecently() {
        let text = AssistantHeadlessAnswer.text(for: "menzil ne kadar", data: data(savedMinutesAgo: 0), now: now)
        XCTAssertTrue(text.contains("Menzil 194 kilometre"))
        XCTAssertTrue(text.contains("Az önce kaydedildi"))
    }
}
