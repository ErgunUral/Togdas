import XCTest
@testable import ToqdasCore

final class ChargingCostEstimateTests: XCTestCase {
    func testACSessionEnergyCostRangeAndRemaining() {
        // 88,5 kWh, %40 → %54, 11 kW civarı (0,207 %/dk), 10 ₺/kWh, hedef %80
        let e = ChargingCostEstimate.make(startPercent: 40, currentPercent: 54, targetPercent: 80,
                                          capacityKWh: 88.5, pricePerKWh: 10, ratePerMinute: 0.207,
                                          startRangeKM: 180, currentRangeKM: 245)
        XCTAssertEqual(e.addedKWh!, 12.39, accuracy: 0.01)
        XCTAssertEqual(e.addedText, "≈ 12,4 kWh · ≈ 136 ₺ · +65 km")
        XCTAssertEqual(e.remainingText(target: 80), "%80'e ≈ 23,0 kWh · ≈ 253 ₺")
        XCTAssertEqual(e.powerText, "≈ 11 kW (AC)")
    }

    func testDCUsesLowerLossAndNoPriceIsDash() {
        let e = ChargingCostEstimate.make(startPercent: 20, currentPercent: 30, targetPercent: nil,
                                          capacityKWh: 88.5, pricePerKWh: nil, ratePerMinute: 1.8,
                                          startRangeKM: nil, currentRangeKM: nil)
        XCTAssertTrue(e.isDC)
        XCTAssertEqual(e.addedText, "≈ 8,8 kWh · — ₺")
        XCTAssertNil(e.remainingText(target: nil))
        XCTAssertEqual(ChargingCostEstimate.lossFactor(powerKW: 95), 1.05)
    }

    func testMissingDataIsNotZero() {
        let e = ChargingCostEstimate.make(startPercent: nil, currentPercent: 50, targetPercent: 80,
                                          capacityKWh: 88.5, pricePerKWh: 10, ratePerMinute: nil,
                                          startRangeKM: nil, currentRangeKM: 200)
        XCTAssertEqual(e.addedText, "— kWh · — ₺")
        XCTAssertNil(e.powerText)
    }

    func testMonthEstimateCountsOnlyThisMonth() {
        let now = Date(timeIntervalSince1970: 1_796_000_000)
        let old = now.addingTimeInterval(-40 * 86_400)
        let r = ChargingCostEstimate.monthEstimate(
            history: [(start: 20, end: 80, endedAt: now, rate: 0.2), (start: 10, end: 90, endedAt: old, rate: 0.2)],
            capacityKWh: 100, pricePerKWh: 10, now: now)
        XCTAssertEqual(r?.sessions, 1)
        XCTAssertEqual(r!.costTRY, 660, accuracy: 0.01)
        XCTAssertNil(ChargingCostEstimate.monthEstimate(history: [], capacityKWh: 100, pricePerKWh: nil, now: now))
    }

    func testAstorDCPriceUsedForFastCharging() {
        let t = ChargingTariff.astor
        XCTAssertEqual(t.summary, "Astor Şarj: AC 9,89 ₺ · DC 13,99 ₺ (Ekim 2026)")
        let dc = ChargingCostEstimate.make(startPercent: 20, currentPercent: 30, targetPercent: nil,
                                           capacityKWh: 100, pricePerKWh: t.acPerKWh, dcPricePerKWh: t.dcPerKWh,
                                           ratePerMinute: 1.8, startRangeKM: nil, currentRangeKM: nil)
        XCTAssertEqual(dc.addedCostTRY!, 10 * 13.99 * 1.05, accuracy: 0.01)
        let ac = ChargingCostEstimate.make(startPercent: 20, currentPercent: 30, targetPercent: nil,
                                           capacityKWh: 100, pricePerKWh: t.acPerKWh, dcPricePerKWh: t.dcPerKWh,
                                           ratePerMinute: 0.2, startRangeKM: nil, currentRangeKM: nil)
        XCTAssertEqual(ac.addedCostTRY!, 10 * 9.89 * 1.10, accuracy: 0.01)
    }
}
