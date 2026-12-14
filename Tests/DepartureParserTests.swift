import XCTest
@testable import ToqdasCore

final class DepartureParserTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return c
    }

    /// 14 Aralık 2026, 18:00 (İstanbul).
    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 18))!
    }

    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    func testTomorrowClockTime() {
        XCTAssertEqual(DepartureParser.parse("yarın 08:00'de yola çıkacağım", now: now, calendar: calendar),
                       at(15, 8))
    }

    func testFutureTodayUsesToday() {
        XCTAssertEqual(DepartureParser.parse("saat 23'te çıkacağım", now: now, calendar: calendar),
                       at(14, 23))
    }

    func testPastTodayRollsToTomorrow() {
        XCTAssertEqual(DepartureParser.parse("saat 9'da çıkıyorum", now: now, calendar: calendar),
                       at(15, 9))
    }

    func testDotSeparatorMinutes() {
        XCTAssertEqual(DepartureParser.parse("yarın 7.30", now: now, calendar: calendar),
                       at(15, 7, 30))
    }

    func testNoTimeReturnsNil() {
        XCTAssertNil(DepartureParser.parse("şarjı ne zaman başlatmalıyım", now: now, calendar: calendar))
    }

    func testInvalidHourReturnsNil() {
        XCTAssertNil(DepartureParser.parse("25:00'te çıkacağım", now: now, calendar: calendar))
    }
}
