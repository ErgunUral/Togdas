import XCTest
@testable import ToqdasCore

final class TireLeakDetectorTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    private let today = Date(timeIntervalSince1970: 1_800_000_000)

    private func day(_ offset: Int) -> Date { cal.date(byAdding: .day, value: -offset, to: today)! }

    private func history(_ values: [String: [Double?]]) -> TirePressureHistory {
        var h = TirePressureHistory()
        for (pos, series) in values {
            for (i, psi) in series.enumerated() {
                h.record(position: pos, psi: psi, on: day(series.count - 1 - i), calendar: cal)
            }
        }
        return h
    }

    func testSingleTireDroppingAgainstStableOthersIsALeak() {
        let h = history(["rearLeft": [36, 35, 34, 33], "rearRight": [36, 36, 36, 36],
                         "frontLeft": [36, 36, 35.8, 36], "frontRight": [36, 36, 36, 36]])
        let f = TireLeakDetector.findings(history: h, today: today, calendar: cal)
        XCTAssertEqual(f.map(\.position), ["rearLeft"])
        XCTAssertEqual(f.first?.drop ?? 0, 3, accuracy: 0.001)
        XCTAssertEqual(f.first?.days, 4)
    }

    func testColdSnapDroppingAllTiresIsNotALeak() {
        let h = history(["rearLeft": [36, 35, 34, 33], "rearRight": [36, 35, 34, 33.5],
                         "frontLeft": [36, 35, 34, 33], "frontRight": [36, 35.2, 34, 33]])
        XCTAssertTrue(TireLeakDetector.findings(history: h, today: today, calendar: cal).isEmpty)
    }

    func testTooFewDaysOrSingleTireGivesNoDecision() {
        let shortH = history(["rearLeft": [36, 32], "rearRight": [36, 36]])
        XCTAssertTrue(TireLeakDetector.findings(history: shortH, today: today, calendar: cal).isEmpty)
        let alone = history(["rearLeft": [36, 34, 32]])
        XCTAssertTrue(TireLeakDetector.findings(history: alone, today: today, calendar: cal).isEmpty)
    }

    func testMissingMeasurementsAreSkippedNeverZero() {
        var h = TirePressureHistory()
        h.record(position: "rearLeft", psi: nil, on: today, calendar: cal)
        h.record(position: "rearLeft", psi: 0, on: today, calendar: cal)
        h.record(position: "rearLeft", psi: .nan, on: today, calendar: cal)
        XCTAssertTrue(h.samples.isEmpty)
    }

    func testSameDayKeepsLatestAndCapsDays() {
        var h = TirePressureHistory()
        h.record(position: "a", psi: 30, on: today, calendar: cal)
        h.record(position: "a", psi: 31, on: today.addingTimeInterval(60), calendar: cal)
        h.record(position: "a", psi: 29, on: today.addingTimeInterval(-60), calendar: cal)
        XCTAssertEqual(h.samples.map(\.psi), [31])
        for i in 0..<40 { h.record(position: "a", psi: 30, on: day(i), calendar: cal) }
        XCTAssertEqual(Set(h.samples.map(\.day)).count, TirePressureHistory.maxDays)
    }

    func testOldDropOutsideWindowIsIgnored() {
        // 10 gün önceki yüksek değer 7 günlük pencereye girmez.
        let h = history(["rearLeft": [40, 40, 40, 33, 33, 33, 33, 33, 33, 33, 33],
                         "rearRight": [36, 36, 36, 36, 36, 36, 36, 36, 36, 36, 36]])
        XCTAssertTrue(TireLeakDetector.findings(history: h, today: today, calendar: cal).isEmpty)
    }

    func testMessageIsHonestAndVinFree() {
        let m = TireLeakDetector.message(.init(position: "rearLeft", drop: 3, latestPSI: 33, days: 4), title: "Sol Arka")
        XCTAssertEqual(m.title, "Sol Arka lastikte basınç düşüyor")
        XCTAssertTrue(m.body.contains("4 günde −3,0 psi"))
        XCTAssertTrue(m.body.contains("olabilir"))
    }

    func testStoreRoundTrip() {
        let defaults = UserDefaults(suiteName: "TireLeak.\(UUID().uuidString)")!
        let store = TirePressureHistoryStore(defaults: defaults)
        var h = TirePressureHistory()
        h.record(position: "a", psi: 33, on: today, calendar: cal)
        store.save(h, vin: "v1")
        XCTAssertEqual(store.load(vin: "V1"), h)
    }
}
