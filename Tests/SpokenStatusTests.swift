import XCTest
@testable import ToqdasCore

final class SpokenStatusTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_900_000_000)

    private func snap(age: TimeInterval = 180, locked: Bool? = true, openDoors: Int = 0,
                      battery: Double? = 23, range: Double? = 106.6, aux: Double? = 72) -> WatchSnapshot {
        WatchSnapshot(vin: "NLT1234567890ABCD", vehicleName: "FFR T10X", locked: locked, doorCount: 4,
                      openDoors: openDoors, trunkAjar: false, powerState: 0, ready: true, bleState: "",
                      updatedAt: now.timeIntervalSince1970 - age, telemetryAge: 1,
                      batteryPercent: battery, rangeKM: range, outsideTemperatureC: 2,
                      auxiliaryBatteryPercent: aux)
    }

    func testFullStatusSentence() {
        XCTAssertEqual(ComplicationPresentation.spokenStatus(snapshot: snap(), now: now),
                       "FFR T10X kilitli. Batarya yüzde 23, menzil 107 kilometre, 12 volt yüzde 72. Veri 3 dk önce alındı.")
    }

    func testMissingValuesAreOmittedNotZeroed() {
        let text = ComplicationPresentation.spokenStatus(snapshot: snap(locked: nil, battery: nil, aux: nil), now: now)
        XCTAssertEqual(text, "FFR T10X kilit durumu bilinmiyor. Menzil 107 kilometre. Veri 3 dk önce alındı.")
        XCTAssertFalse(text.contains("yüzde 0"))
    }

    func testStaleSaysLastKnownAndOpenDoors() {
        let text = ComplicationPresentation.spokenStatus(snapshot: snap(age: 7_300, locked: false, openDoors: 2), now: now)
        XCTAssertTrue(text.hasPrefix("FFR T10X son bilinen durumda kilitsiz, 2 kapı açık."))
        XCTAssertTrue(text.hasSuffix("Veri 2 sa önce alındı."))
    }

    func testNoSnapshotAndNoVin() {
        XCTAssertEqual(ComplicationPresentation.spokenStatus(snapshot: nil, now: now),
                       "Toqdas: henüz araç verisi yok. iPhone'da Toqdas'ı açın.")
        XCTAssertFalse(ComplicationPresentation.spokenStatus(snapshot: snap(), now: now).contains("NLT1234567890ABCD"))
    }
}
