import XCTest
@testable import ToqdasCore

final class AssistantPlanQueryTests: XCTestCase {
    private let a = AssistantPlanQuery.Assumptions(capacityKWh: 88.5, chargerKW: 11, targetPercent: 80)

    func testPlanQueryDetection() {
        XCTAssertTrue(AssistantPlanQuery.isPlanQuery("şarjı ne zaman başlatmalıyım"))
        XCTAssertTrue(AssistantPlanQuery.isPlanQuery("ucuz şarj saati"))
        XCTAssertTrue(AssistantPlanQuery.isPlanQuery("şarj planla"))
    }

    func testNonPlanQueriesAreNotDetected() {
        XCTAssertFalse(AssistantPlanQuery.isPlanQuery("arabanın şarjı kaç"))
        XCTAssertFalse(AssistantPlanQuery.isPlanQuery("arabayı kilitle"))
        XCTAssertFalse(AssistantPlanQuery.isPlanQuery("ne zaman yağmur yağacak"))
    }

    func testAnswerReportsSavingWithCheapWindow() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        let start = calendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 22))!
        let plan = ChargePlan(startAt: start, finishAt: start.addingTimeInterval(3600),
                              energyKWh: 10, cost: 40)
        let text = AssistantPlanQuery.answer(plan: plan, dayPricePerKWh: 10,
                                             hasCheapWindow: true, calendar: calendar, assumptions: a)
        XCTAssertTrue(text.contains("22:00"))
        XCTAssertTrue(text.contains("40 ₺"))
        XCTAssertTrue(text.contains("60 ₺ kazanç"))
    }

    func testAnswerWithoutTariffSaysSo() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let plan = ChargePlan(startAt: start, finishAt: start, energyKWh: 10, cost: 100)
        let text = AssistantPlanQuery.answer(plan: plan, dayPricePerKWh: 10,
                                             hasCheapWindow: false, calendar: calendar, assumptions: a)
        XCTAssertTrue(text.contains("Gece tarifesi tanımlı değil"))
    }

    func testNilPlanReportsInfeasible() {
        let text = AssistantPlanQuery.answer(plan: nil, dayPricePerKWh: 10,
                                             hasCheapWindow: false, calendar: .current, assumptions: a)
        XCTAssertTrue(text.contains("ulaşılamıyor"))
    }

    func testAnswerStatesUsedAssumptions() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let plan = ChargePlan(startAt: start, finishAt: start, energyKWh: 10, cost: 100)
        let custom = AssistantPlanQuery.Assumptions(capacityKWh: 60, chargerKW: 7.4, targetPercent: 90)
        let text = AssistantPlanQuery.answer(plan: plan, dayPricePerKWh: 10, hasCheapWindow: false,
                                             calendar: calendar, assumptions: custom)
        XCTAssertTrue(text.contains("7,4 kW"))
        XCTAssertTrue(text.contains("60,0 kWh"))
        XCTAssertTrue(text.contains("%90"))
    }
}
