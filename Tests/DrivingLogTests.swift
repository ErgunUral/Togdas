import XCTest
@testable import ToqdasCore

final class DrivingLogTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    private let t0 = Date(timeIntervalSince1970: 1_800_000_000)   // günün içi

    func testDrivingSegmentCountsKmAndConsumption() {
        var log = DrivingLog()
        log.record(odometerKM: 1_000, batteryPercent: 80, outsideC: -2, at: t0, calendar: cal)
        log.record(odometerKM: 1_040, batteryPercent: 72, outsideC: 0, at: t0 + 3_600, calendar: cal)
        let d = log.day(t0, calendar: cal)!
        XCTAssertEqual(d.km, 40)
        XCTAssertEqual(d.percentPer100KM ?? 0, 20, accuracy: 0.001)
        XCTAssertEqual(DrivingLog.consumptionText(d), "%20,0 /100 km")
        XCTAssertEqual(d.averageTemperature ?? 99, -1, accuracy: 0.001)
    }

    func testChargingBetweenSamplesCountsKmButNotConsumption() {
        var log = DrivingLog()
        log.record(odometerKM: 1_000, batteryPercent: 40, outsideC: nil, at: t0, calendar: cal)
        log.record(odometerKM: 1_020, batteryPercent: 90, outsideC: nil, at: t0 + 7_200, calendar: cal)
        let d = log.day(t0, calendar: cal)!
        XCTAssertEqual(d.km, 20)
        XCTAssertNil(d.percentPer100KM, "şarjlı aralık tüketime girmez")
        XCTAssertEqual(DrivingLog.consumptionText(d), "—")
    }

    func testShortDrivingHasNoConsumptionFigure() {
        var log = DrivingLog()
        log.record(odometerKM: 1_000, batteryPercent: 80, outsideC: nil, at: t0, calendar: cal)
        log.record(odometerKM: 1_005, batteryPercent: 79, outsideC: nil, at: t0 + 600, calendar: cal)
        XCTAssertEqual(log.day(t0, calendar: cal)?.km, 5)
        XCTAssertNil(log.day(t0, calendar: cal)?.percentPer100KM)
    }

    func testInvalidOrBackwardDataIsIgnored() {
        var log = DrivingLog()
        log.record(odometerKM: nil, batteryPercent: 80, outsideC: nil, at: t0, calendar: cal)
        XCTAssertNil(log.last)
        log.record(odometerKM: 1_000, batteryPercent: 80, outsideC: nil, at: t0, calendar: cal)
        log.record(odometerKM: 990, batteryPercent: 79, outsideC: nil, at: t0 + 60, calendar: cal)
        log.record(odometerKM: 5_000, batteryPercent: 70, outsideC: nil, at: t0 + 120, calendar: cal)
        XCTAssertEqual(log.day(t0, calendar: cal)?.km ?? -1, 0, "geri giden ve uçuk sıçrama yok sayılır")
    }

    func testOutOfOrderSampleDoesNotRewindBaseline() {
        var log = DrivingLog()
        log.record(odometerKM: 1_000, batteryPercent: 80, outsideC: nil, at: t0 + 600, calendar: cal)
        log.record(odometerKM: 900, batteryPercent: 90, outsideC: nil, at: t0, calendar: cal)
        XCTAssertEqual(log.last?.odometerKM, 1_000)
    }

    func testSevenDaySummaryAggregates() {
        var log = DrivingLog()
        var odo = 1_000.0, batt = 90.0
        for dayIndex in (0..<3).reversed() {   // eskiden yeniye
            let base = cal.date(byAdding: .day, value: -dayIndex, to: t0)!
            log.record(odometerKM: odo, batteryPercent: batt, outsideC: 5, at: base - 7_200, calendar: cal)
            odo += 50; batt -= 9
            log.record(odometerKM: odo, batteryPercent: batt, outsideC: 5, at: base - 3_600, calendar: cal)
        }
        let s = log.summary(lastDays: 7, today: t0, calendar: cal)
        XCTAssertGreaterThanOrEqual(s.km, 150)
        XCTAssertNotNil(s.percentPer100KM)
    }

    func testStoreRoundTripAndKmText() {
        let store = DrivingLogStore(defaults: UserDefaults(suiteName: "DrivingLog.\(UUID().uuidString)")!)
        var log = DrivingLog()
        log.record(odometerKM: 10, batteryPercent: 50, outsideC: nil, at: t0, calendar: cal)
        store.save(log, vin: "v")
        XCTAssertEqual(store.load(vin: "V"), log)
        XCTAssertEqual(DrivingLog.kmText(0.2), "0 km")
        XCTAssertEqual(DrivingLog.kmText(42.4), "42 km")
    }
}
