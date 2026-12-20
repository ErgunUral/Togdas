import XCTest
@testable import ToqdasCore

final class AuxiliaryBatteryRapidDropTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private func date(_ day: Int, hour: Int, minute: Int = 0) -> Date {
        var comps = DateComponents()
        comps.year = 2026; comps.month = 12; comps.day = day
        comps.hour = hour; comps.minute = minute
        return calendar.date(from: comps)!
    }

    private func history(_ points: [(Int, Date, Int)]) -> AuxiliaryBatteryHistory {
        var h = AuxiliaryBatteryHistory()
        for (_, at, percent) in points {
            _ = h.record(percent: Double(percent), on: at, calendar: calendar)
        }
        return h
    }

    func testRealCaseTriggersBeforeAbsoluteThreshold() {
        // 19.12 23:59 %74 → 20.12 16:41 %42: 16,7 saatte 32 puan; %40'ın üstünde.
        let h = history([(0, date(19, hour: 23, minute: 59), 74),
                         (0, date(20, hour: 16, minute: 41), 42)])
        let drop = AuxiliaryBatteryRapidDrop.detect(in: h)
        XCTAssertEqual(drop?.fromPercent, 74)
        XCTAssertEqual(drop?.toPercent, 42)
        XCTAssertNotNil(drop)
        XCTAssertGreaterThan(drop?.hours ?? 0, 16)
        XCTAssertLessThan(drop?.hours ?? 99, 17)
    }

    func testNineIsNotEnoughTenTriggers() {
        // Günlük kayıt: iki ölçüm farklı günlerde olmalı (aynı günde en son ölçüm kalır).
        let nine = history([(0, date(19, hour: 23), 70), (0, date(20, hour: 9), 61)])
        XCTAssertNil(AuxiliaryBatteryRapidDrop.detect(in: nine), "9 puan eşik altı")
        let ten = history([(0, date(19, hour: 23), 70), (0, date(20, hour: 9), 60)])
        XCTAssertEqual(AuxiliaryBatteryRapidDrop.detect(in: ten)?.drop, 10)
    }

    func testDropOverLongWindowIsIgnored() {
        // 30 saatlik fark: "hızlı" değil, eski veri.
        let h = history([(0, date(18, hour: 0), 80), (0, date(19, hour: 6), 50)])
        XCTAssertNil(AuxiliaryBatteryRapidDrop.detect(in: h))
    }

    func testRiseNeverTriggers() {
        let h = history([(0, date(19, hour: 23), 40), (0, date(20, hour: 9), 75)])
        XCTAssertNil(AuxiliaryBatteryRapidDrop.detect(in: h), "şarj sonrası artış uyarı üretmez")
    }

    func testNeedsTwoMeasurements() {
        XCTAssertNil(AuxiliaryBatteryRapidDrop.detect(in: AuxiliaryBatteryHistory()))
        XCTAssertNil(AuxiliaryBatteryRapidDrop.detect(in: history([(0, date(19, hour: 10), 30)])))
    }

    func testUsesLastTwoMeasurementsOnly() {
        // Önce büyük düşüş, sonra stabil: son iki ölçüm stabil → uyarı yok.
        let h = history([(0, date(18, hour: 10), 90), (0, date(19, hour: 10), 60),
                         (0, date(20, hour: 10), 58)])
        XCTAssertNil(AuxiliaryBatteryRapidDrop.detect(in: h))
    }
}
