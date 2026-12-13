import XCTest
@testable import ToqdasCore

final class DailySummaryInputTests: XCTestCase {
    private let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return c
    }()

    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        var comps = DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)
        comps.timeZone = cal.timeZone
        return cal.date(from: comps)!
    }

    func testOnlyTodayIsIncludedInOrder() {
        let now = date(13, 12)
        let built = DailySummaryInput.build([
            .init(date: date(12, 23), message: "dün"),
            .init(date: date(13, 9), message: "ikinci"),
            .init(date: date(13, 8), message: "ilk"),
        ], now: now, calendar: cal)
        XCTAssertEqual(built.lineCount, 2)
        XCTAssertEqual(built.text, "08:00 ilk\n09:00 ikinci")
    }

    func testEmptyDayIsEmptyNotInvented() {
        let built = DailySummaryInput.build([.init(date: date(12, 10), message: "x")], now: date(13, 12), calendar: cal)
        XCTAssertTrue(built.isEmpty)
        XCTAssertEqual(built.text, "")
    }

    func testVinAndLongTokensAreRedacted() {
        let vin = "NL1CSU0P60G064536"
        let built = DailySummaryInput.build([
            .init(date: date(13, 10), message: "araç \(vin) kilitlendi"),
            .init(date: date(13, 10, 5), message: "token abcdefghijklmnopqrstuvwxyz0123456789 geçersiz"),
            .init(date: date(13, 10, 9), message: "link seId=AQIDBAUG&no=BwgJCgsM"),
        ], now: date(13, 12), calendar: cal)
        XCTAssertFalse(built.text.contains(vin))
        XCTAssertFalse(built.text.contains("abcdefghijklmnop"))
        XCTAssertFalse(built.text.contains("AQIDBAUG"))
        XCTAssertTrue(built.text.contains("[gizli]"))
    }

    func testLineAndCharacterLimitsKeepNewest() {
        let now = date(13, 12)
        let many = (0..<100).map { DailySummaryInput.Entry(date: date(13, 0, $0 % 60), message: "olay \($0)") }
        let built = DailySummaryInput.build(many, now: now, calendar: cal)
        XCTAssertLessThanOrEqual(built.lineCount, DailySummaryInput.maxLines)
        XCTAssertTrue(built.text.contains("olay 99"), "en yeni satır korunmalı")
        let long = DailySummaryInput.Entry(date: date(13, 10), message: String(repeating: "a ", count: 400))
        let one = DailySummaryInput.build([long], now: now, calendar: cal)
        XCTAssertTrue(one.text.count <= DailySummaryInput.maxCharacters)
    }

    func testPromptCarriesLinesAndInstructionsAreTurkish() {
        let built = DailySummaryInput.build([.init(date: date(13, 9), message: "kilitlendi")], now: date(13, 12), calendar: cal)
        let prompt = DailySummaryInput.prompt(for: built)
        XCTAssertTrue(prompt.contains("09:00 kilitlendi"))
        XCTAssertTrue(DailySummaryInput.instructions.contains("uydurma"))
    }
}
