import XCTest
@testable import ToqdasCore

final class ColdMorningPolicyTests: XCTestCase {
    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return c
    }()

    private func date(_ h: Int, _ m: Int, dayOffset: Int = 0) -> Date {
        let base = cal.date(from: DateComponents(year: 2026, month: 12, day: 11, hour: h, minute: m))!
        return cal.date(byAdding: .day, value: dayOffset, to: base)!
    }

    func testSchedulesOnlyWhenColdKnownAndFresh() {
        XCTAssertTrue(ColdMorningPolicy.shouldSchedule(enabled: true, outsideC: -2, readingAge: 600))
        XCTAssertTrue(ColdMorningPolicy.shouldSchedule(enabled: true, outsideC: 3, readingAge: 600), "eşik dahil")
        XCTAssertFalse(ColdMorningPolicy.shouldSchedule(enabled: true, outsideC: 3.1, readingAge: 600))
        XCTAssertFalse(ColdMorningPolicy.shouldSchedule(enabled: false, outsideC: -5, readingAge: 600))
        XCTAssertFalse(ColdMorningPolicy.shouldSchedule(enabled: true, outsideC: nil, readingAge: 600), "bilinmeyen = öneri yok")
        XCTAssertFalse(ColdMorningPolicy.shouldSchedule(enabled: true, outsideC: -5, readingAge: 13 * 3_600), "eski ölçüm")
    }

    func testNextFireIsTodayBeforeDepartureOtherwiseTomorrow() {
        // Kalkış 08:00 → 07:45.
        XCTAssertEqual(ColdMorningPolicy.nextFireDate(departureMinutes: 480, now: date(6, 0), calendar: cal), date(7, 45))
        XCTAssertEqual(ColdMorningPolicy.nextFireDate(departureMinutes: 480, now: date(7, 50), calendar: cal),
                       date(7, 45, dayOffset: 1))
    }

    func testDepartureJustAfterMidnightWrapsToPreviousEvening() {
        // Kalkış 00:10 → 23:55.
        XCTAssertEqual(ColdMorningPolicy.nextFireDate(departureMinutes: 10, now: date(20, 0), calendar: cal), date(23, 55))
    }

    func testContentIsHonestAboutLastKnownValue() {
        let c = ColdMorningPolicy.content(outsideC: -1.6, departureMinutes: 480)
        XCTAssertEqual(c.title, "Soğuk sabah: araç ısıtılsın mı?")
        XCTAssertEqual(c.body, "Son bilinen dış sıcaklık −2 °C. Kalkışın 08:00. Klimayı açmak için dokun; komut onayınla gönderilir.")
        XCTAssertEqual(ColdMorningPolicy.departureText(1_445), "00:05")
    }
}
