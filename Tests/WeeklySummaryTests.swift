import XCTest
@testable import ToqdasCore

final class WeeklySummaryTests: XCTestCase {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return c
    }

    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 18))!
    }

    private func day(_ offset: Int, km: Double) -> DrivingLog.Day {
        let date = calendar.date(byAdding: .day, value: -offset, to: now)!
        return DrivingLog.Day(day: DrivingLog.dayKey(date, calendar: calendar), km: km)
    }

    private func session(daysAgo: Int, from: Double?, to: Double?) -> ChargingHistoryEntry {
        let t = calendar.date(byAdding: .day, value: -daysAgo, to: now)!.timeIntervalSince1970
        return ChargingHistoryEntry(startedAt: t, endedAt: t + 3600, startPercent: from,
                                    endPercent: to, ratePerMinute: nil)
    }

    func testKilometersOnlyFromWindow() {
        let summary = WeeklySummary.make(now: now, calendar: calendar,
                                         drivingDays: [day(0, km: 50), day(3, km: 20), day(8, km: 100)],
                                         sessions: [], capacityKWh: 88.5, pricePerKWh: 10)
        XCTAssertEqual(summary.kilometers, 70, accuracy: 0.0001)
    }

    func testSessionsOutsideWindowIgnored() {
        let summary = WeeklySummary.make(now: now, calendar: calendar, drivingDays: [],
                                         sessions: [session(daysAgo: 1, from: 20, to: 80),
                                                    session(daysAgo: 10, from: 20, to: 80)],
                                         capacityKWh: 88.5, pricePerKWh: 10)
        XCTAssertEqual(summary.chargeSessions, 1)
    }

    func testEnergyAndCostEstimate() {
        let summary = WeeklySummary.make(now: now, calendar: calendar, drivingDays: [],
                                         sessions: [session(daysAgo: 1, from: 20, to: 80)],
                                         capacityKWh: 88.5, pricePerKWh: 10)
        XCTAssertEqual(summary.estimatedKWh ?? 0, 53.1, accuracy: 0.0001)
        XCTAssertEqual(summary.estimatedCost ?? 0, 531, accuracy: 0.01)
    }

    func testNoPercentMeansNoEstimate() {
        let summary = WeeklySummary.make(now: now, calendar: calendar, drivingDays: [],
                                         sessions: [session(daysAgo: 1, from: nil, to: nil)],
                                         capacityKWh: 88.5, pricePerKWh: 10)
        XCTAssertEqual(summary.chargeSessions, 1)
        XCTAssertNil(summary.estimatedKWh)
        XCTAssertNil(summary.estimatedCost)
    }

    func testTextStartsWithWindowAndKilometers() {
        let summary = WeeklySummary.make(now: now, calendar: calendar,
                                         drivingDays: [day(0, km: 50)], sessions: [],
                                         capacityKWh: 88.5, pricePerKWh: 10)
        XCTAssertTrue(summary.text.hasPrefix("Son 7 gün: 50 km sürüş"))
    }
}

final class AssistantWeeklyQueryTests: XCTestCase {
    func testWeeklyQueryDetection() {
        XCTAssertTrue(AssistantWeeklyQuery.isWeeklyQuery("bu hafta ne kadar sürdüm"))
        XCTAssertTrue(AssistantWeeklyQuery.isWeeklyQuery("haftalık özet"))
        XCTAssertTrue(AssistantWeeklyQuery.isWeeklyQuery("son 7 gün şarj"))
        XCTAssertFalse(AssistantWeeklyQuery.isWeeklyQuery("arabanın şarjı kaç"))
    }
}
