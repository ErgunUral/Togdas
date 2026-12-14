import XCTest
@testable import ToqdasCore

final class ChargePlannerTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return c
    }

    private func date(_ hour: Int, _ minute: Int = 0) -> Date {
        var parts = DateComponents()
        parts.year = 2026; parts.month = 12; parts.day = 14
        parts.hour = hour; parts.minute = minute
        parts.timeZone = calendar.timeZone
        return calendar.date(from: parts)!
    }

    private var night: TariffWindow { TariffWindow(startHour: 22, endHour: 6, pricePerKWh: 4) }

    func testWithoutCheapWindowStartsNowAtDayPrice() {
        let plan = ChargePlanner.plan(now: date(18), startPercent: 20, targetPercent: 30,
                                      capacityKWh: 100, chargerKW: 10, dayPricePerKWh: 10,
                                      cheapWindow: nil, departure: nil, calendar: calendar)
        XCTAssertEqual(plan?.startAt, date(18))
        XCTAssertEqual(plan?.energyKWh ?? 0, 10, accuracy: 0.0001)
        XCTAssertEqual(plan?.cost ?? 0, 100, accuracy: 0.01)
    }

    func testPicksCheapNightWindow() {
        let plan = ChargePlanner.plan(now: date(18), startPercent: 20, targetPercent: 30,
                                      capacityKWh: 100, chargerKW: 10, dayPricePerKWh: 10,
                                      cheapWindow: night, departure: nil, calendar: calendar)
        XCTAssertEqual(plan?.startAt, date(22))
        XCTAssertEqual(plan?.cost ?? 0, 40, accuracy: 0.01)
    }

    func testDepartureForcesEarlierStart() {
        // Gece penceresi 22:00'de açılıyor ama 21:30'da yola çıkılacak: şarj
        // pencereye girmeden bitmeli; tüm saatler gündüz fiyatında olduğundan
        // en erken başlangıç (şimdi) seçilir.
        let plan = ChargePlanner.plan(now: date(18), startPercent: 20, targetPercent: 30,
                                      capacityKWh: 100, chargerKW: 10, dayPricePerKWh: 10,
                                      cheapWindow: night, departure: date(21, 30), calendar: calendar)
        XCTAssertEqual(plan?.startAt, date(18))
        XCTAssertLessThanOrEqual(plan?.finishAt ?? .distantFuture, date(21, 30))
    }

    func testInfeasibleDepartureReturnsNil() {
        let plan = ChargePlanner.plan(now: date(18), startPercent: 20, targetPercent: 80,
                                      capacityKWh: 100, chargerKW: 10, dayPricePerKWh: 10,
                                      cheapWindow: night, departure: date(18, 30), calendar: calendar)
        XCTAssertNil(plan)
    }

    func testInvalidInputReturnsNil() {
        XCTAssertNil(ChargePlanner.plan(now: date(18), startPercent: 50, targetPercent: 40,
                                        capacityKWh: 100, chargerKW: 10, dayPricePerKWh: 10,
                                        cheapWindow: nil, departure: nil, calendar: calendar))
        XCTAssertNil(ChargePlanner.plan(now: date(18), startPercent: 10, targetPercent: 50,
                                        capacityKWh: 100, chargerKW: 0, dayPricePerKWh: 10,
                                        cheapWindow: nil, departure: nil, calendar: calendar))
    }

    func testWindowWrapsMidnight() {
        XCTAssertTrue(night.contains(hour: 23))
        XCTAssertTrue(night.contains(hour: 3))
        XCTAssertFalse(night.contains(hour: 12))
    }
}
