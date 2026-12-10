import XCTest
@testable import ToqdasCore

final class ComplicationGaugeTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let utc = TimeZone(identifier: "UTC")!

    private func snap(age: TimeInterval = 10, locked: Bool? = true,
                      doorCount: Int = 4, openDoors: Int = 0, trunk: Bool? = false,
                      battery: Double? = 64, odometer: Double? = 27_942.1,
                      inside: Double? = 14.1, outside: Double? = -1.3,
                      charging: Bool? = nil, target: Int? = nil, rate: Double? = nil,
                      tirePSI: Double? = nil, tirePos: String? = nil, tireSev: String? = nil,
                      maintTitle: String? = nil, maintDue: Double? = nil,
                      climateOn: Bool? = nil, climateAge: TimeInterval? = nil,
                      lastCommand: String? = nil, ready: Bool = true, recovering: Bool? = nil,
                      proximity: Bool = true, lastSeen: String? = nil, quality: String? = nil) -> WatchSnapshot {
        WatchSnapshot(vin: "", vehicleName: "T10X", locked: locked, doorCount: doorCount, openDoors: openDoors,
                      trunkAjar: trunk, powerState: 0, ready: ready, bleState: ready ? "Komut hazır" : "Bağlı değil",
                      updatedAt: now.timeIntervalSince1970 - age, telemetryAge: 1,
                      batteryPercent: battery, rangeKM: 300, outsideTemperatureC: outside,
                      insideTemperatureC: inside, auxiliaryBatteryPercent: 75, odometerKM: odometer,
                      proximityEnabled: proximity, recovering: recovering, lastCommandText: lastCommand,
                      lastSeenText: lastSeen, sessionQualityText: quality,
                      chargingActive: charging, chargingTargetPercent: target,
                      chargingRatePerMinute: rate, tireMinPSI: tirePSI, tireMinPosition: tirePos,
                      tireMinSeverity: tireSev, maintenanceTitle: maintTitle, maintenanceDueKM: maintDue,
                      climateOn: climateOn,
                      climateStatusAt: climateAge.map { now.timeIntervalSince1970 - $0 })
    }

    private func tile(_ g: ComplicationGauge, _ s: WatchSnapshot?) -> ComplicationTile {
        ComplicationPresentation.tile(g, snapshot: s, now: now, timeZone: utc)
    }

    func testRawValuesAreStableForIntentStorage() {
        XCTAssertEqual(ComplicationGauge.auxiliary.rawValue, "auxiliary")
        XCTAssertEqual(ComplicationGauge.allCases.count, 17)
        XCTAssertEqual(Set(ComplicationGauge.allCases.map(\.rawValue)).count, 17)
    }

    func testNoSnapshotEveryGaugeIsDashNeverZero() {
        for g in ComplicationGauge.allCases {
            let t = tile(g, nil)
            XCTAssertEqual(t.valueText, "—", g.rawValue)
            XCTAssertNil(t.fraction, g.rawValue)
            XCTAssertEqual(t.tone, .neutral, g.rawValue)
        }
    }

    func testDoorsClosedOpenTrunkAndUnknown() {
        XCTAssertEqual(tile(.doors, snap()).valueText, "Kapalı")
        XCTAssertEqual(tile(.doors, snap()).tone, .positive)
        let open = tile(.doors, snap(openDoors: 2, trunk: true))
        XCTAssertEqual(open.valueText, "2 açık")
        XCTAssertEqual(open.detailText, "2 kapı açık · bagaj açık")
        XCTAssertEqual(open.tone, .warning)
        XCTAssertEqual(tile(.doors, snap(trunk: true)).valueText, "Bagaj")
        XCTAssertEqual(tile(.doors, snap(doorCount: 0, trunk: nil)).valueText, "—")
    }

    func testTemperaturesAndFrostWarning() {
        XCTAssertEqual(tile(.insideTemperature, snap()).valueText, "14°")
        XCTAssertEqual(tile(.insideTemperature, snap()).detailText, "İç 14,1 °C")
        let out = tile(.outsideTemperature, snap())
        XCTAssertEqual(out.valueText, "-1°")
        XCTAssertEqual(out.tone, .warning)
        XCTAssertTrue(out.detailText.contains("don riski"))
        XCTAssertEqual(tile(.outsideTemperature, snap(outside: 12)).tone, .positive)
        XCTAssertEqual(tile(.insideTemperature, snap(inside: nil)).valueText, "—")
        XCTAssertEqual(tile(.insideTemperature, snap(inside: 0)).valueText, "0°", "gerçek 0 korunur")
    }

    func testChargingFillsTowardTarget() {
        let t = tile(.charging, snap(battery: 64, charging: true, target: 80))
        XCTAssertEqual(t.valueText, "%64")
        XCTAssertEqual(t.fraction ?? 0, 0.8, accuracy: 0.001)
        XCTAssertEqual(t.detailText, "Şarjda %64 → %80")
        XCTAssertEqual(tile(.charging, snap()).valueText, "Yok")
        XCTAssertEqual(tile(.charging, snap(battery: nil)).valueText, "—")
    }

    func testChargeFinishEstimateRequiresMeasuredRate() {
        // 16 puan / 0,4 %/dk = 40 dk → 10 sn önce güncellenmiş veri + 40 dk.
        let t = tile(.chargeFinish, snap(battery: 64, charging: true, target: 80, rate: 0.4))
        let expected = ComplicationPresentation.clockText(now.addingTimeInterval(-10 + 2_400), timeZone: utc)
        XCTAssertEqual(t.valueText, expected)
        XCTAssertTrue(t.detailText.contains("tahmin"))
        XCTAssertEqual(tile(.chargeFinish, snap(charging: true, target: 80, rate: nil)).valueText, "—")
        XCTAssertEqual(tile(.chargeFinish, snap(charging: true, target: 80, rate: 0.01)).valueText, "—")
        XCTAssertEqual(tile(.chargeFinish, snap(battery: 82, charging: true, target: 80, rate: 0.4)).valueText, "Hedef")
        XCTAssertEqual(tile(.chargeFinish, snap()).valueText, "—", "şarj yokken tahmin yok")
    }

    func testClimateOnlyVerifiedAndAgesOut() {
        XCTAssertEqual(tile(.climate, snap()).valueText, "—")
        let fresh = tile(.climate, snap(climateOn: true, climateAge: 120))
        XCTAssertEqual(fresh.valueText, "Açık")
        XCTAssertEqual(fresh.tone, .positive)
        XCTAssertTrue(fresh.detailText.contains("doğrulandı"))
        let old = tile(.climate, snap(climateOn: true, climateAge: 3_600))
        XCTAssertEqual(old.tone, .warning)
        XCTAssertTrue(old.detailText.contains("eski"))
    }

    func testTireUsesPhoneSeverityNotGuess() {
        XCTAssertEqual(tile(.tire, snap()).valueText, "—")
        let low = tile(.tire, snap(tirePSI: 28.6, tirePos: "Sol Arka", tireSev: "low"))
        XCTAssertEqual(low.valueText, "29")
        XCTAssertEqual(low.detailText, "Sol Arka 29 psi · düşük")
        XCTAssertEqual(low.tone, .warning)
        XCTAssertEqual(tile(.tire, snap(tirePSI: 24, tireSev: "critical")).tone, .negative)
        XCTAssertEqual(tile(.tire, snap(tirePSI: 36)).tone, .positive)
    }

    func testMaintenanceRemainingOverdueAndMissing() {
        XCTAssertEqual(tile(.maintenance, snap()).detailText, "Planlı bakım yok")
        let ok = tile(.maintenance, snap(maintTitle: "Periyodik", maintDue: 30_082))
        XCTAssertEqual(ok.valueText, "2,1b")
        XCTAssertEqual(ok.detailText, "Periyodik · 2.140 km kaldı")
        XCTAssertEqual(ok.tone, .positive)
        XCTAssertEqual(tile(.maintenance, snap(maintDue: 28_300)).tone, .warning)
        let late = tile(.maintenance, snap(maintDue: 27_800))
        XCTAssertEqual(late.valueText, "Gecikti")
        XCTAssertEqual(late.tone, .negative)
        XCTAssertEqual(tile(.maintenance, snap(odometer: nil, maintDue: 30_000)).valueText, "—")
    }

    func testOdometerFormatting() {
        XCTAssertEqual(tile(.odometer, snap()).valueText, "27,9b")
        XCTAssertEqual(tile(.odometer, snap()).detailText, "27.942 km")
        XCTAssertEqual(tile(.odometer, snap(odometer: 640)).valueText, "640")
    }

    func testLastCommandKeepsVerificationLanguage() {
        XCTAssertEqual(tile(.lastCommand, snap(lastCommand: "Kilit açma · doğrulandı · 22:26")).valueText, "Doğrulandı")
        let fail = tile(.lastCommand, snap(lastCommand: "Kilitleme · doğrulanamadı · 22:30"))
        XCTAssertEqual(fail.valueText, "Belirsiz")
        XCTAssertEqual(fail.tone, .warning)
        XCTAssertEqual(tile(.lastCommand, snap(lastCommand: "Klima · doğrulama yok · 22:31")).valueText, "Bekliyor")
        XCTAssertEqual(tile(.lastCommand, snap()).valueText, "—")
    }

    func testLinkAndProximity() {
        XCTAssertEqual(tile(.link, snap()).valueText, "Hazır")
        XCTAssertEqual(tile(.link, snap(ready: false, recovering: true)).valueText, "Bağlanıyor")
        XCTAssertEqual(tile(.link, snap(ready: false)).valueText, "Yok")
        XCTAssertEqual(tile(.link, snap(age: 4_000)).valueText, "Eski")
        XCTAssertEqual(tile(.proximity, snap()).valueText, "Açık")
        XCTAssertEqual(tile(.proximity, snap(proximity: false)).valueText, "Kapalı")
    }

    func testLastSeenAndSessionQuality() {
        XCTAssertEqual(tile(.lastSeen, snap(lastSeen: "3 dakika önce · BLE")).valueText, "3 dk")
        XCTAssertEqual(tile(.lastSeen, snap()).valueText, "—")
        let q = tile(.sessionQuality, snap(quality: "20 oturum · 8 zayıf · ort -85 dBm"))
        XCTAssertEqual(q.valueText, "8/20")
        XCTAssertEqual(q.tone, .positive)
        XCTAssertEqual(tile(.sessionQuality, snap(quality: "10 oturum · 7 zayıf · ort -95 dBm")).tone, .warning)
    }

    func testStaleKeepsValueButWarnsInDetail() {
        let t = tile(.insideTemperature, snap(age: 4_000))
        XCTAssertEqual(t.valueText, "14°")
        XCTAssertEqual(t.tone, .warning)
        XCTAssertTrue(t.detailText.contains("eski (1 sa)"))
    }

    func testNewSnapshotFieldsSurviveComplicationCopyAndOldPayloads() throws {
        let s = snap(charging: true, target: 80, rate: 0.4, tirePSI: 29, tirePos: "Sol Arka", tireSev: "low",
                     maintTitle: "Periyodik", maintDue: 30_000, climateOn: true, climateAge: 60,
                     lastSeen: "az önce · BLE", quality: "5 oturum · 1 zayıf · ort -80 dBm")
        let copy = s.complicationCopy
        XCTAssertEqual(copy.chargingRatePerMinute, 0.4)
        XCTAssertEqual(copy.tireMinSeverity, "low")
        XCTAssertEqual(copy.maintenanceDueKM, 30_000)
        XCTAssertEqual(copy.climateOn, true)
        XCTAssertEqual(copy.lastSeenText, "az önce · BLE")
        XCTAssertEqual(copy.sessionQualityText, "5 oturum · 1 zayıf · ort -80 dBm")
        XCTAssertEqual(copy.vin, "")
        let round = try JSONDecoder().decode(WatchSnapshot.self, from: JSONEncoder().encode(copy))
        XCTAssertEqual(round.tireMinPosition, "Sol Arka")
        // Eski biçim (yeni alanlar yok) sorunsuz okunur.
        let old = #"{"vin":"","vehicleName":"T10X","updatedAt":1}"#.data(using: .utf8)!
        let decoded = try JSONDecoder().decode(WatchSnapshot.self, from: old)
        XCTAssertNil(decoded.tireMinPSI)
        XCTAssertNil(decoded.climateOn)
    }

    func testNoGaugeTextContainsVin() {
        let vin = "NLT1234567890ABCD"
        let s = WatchSnapshot(vin: vin, vehicleName: "T10X", locked: true, doorCount: 4, openDoors: 0,
                              trunkAjar: false, powerState: 0, ready: true, bleState: "Komut hazır",
                              updatedAt: now.timeIntervalSince1970, telemetryAge: 1,
                              batteryPercent: 50, rangeKM: 200, outsideTemperatureC: 5)
        for g in ComplicationGauge.allCases {
            let t = tile(g, s)
            XCTAssertFalse(t.valueText.contains(vin) || t.detailText.contains(vin), g.rawValue)
        }
    }

    func testGroupingAndCompact() {
        XCTAssertEqual(ComplicationPresentation.grouped(1_234_567), "1.234.567")
        XCTAssertEqual(ComplicationPresentation.grouped(999), "999")
        XCTAssertEqual(ComplicationPresentation.compactKM(2_140), "2,1b")
    }
}
