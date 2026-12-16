import Foundation
import Testing
@testable import Toqdas

struct ChargingBudgetTests {
    @Test func classifiesBudgetBoundaries() {
        #expect(ChargingBudget(limitTRY: 0, spentTRY: 100).status == .unset)
        #expect(ChargingBudget(limitTRY: 1_000, spentTRY: 799.99).status == .normal)
        #expect(ChargingBudget(limitTRY: 1_000, spentTRY: 800).status == .nearLimit)
        #expect(ChargingBudget(limitTRY: 1_000, spentTRY: 1_000).status == .nearLimit)
        #expect(ChargingBudget(limitTRY: 1_000, spentTRY: 1_000.01).status == .exceeded)
    }

    @Test func clampsInvalidBudgetInputs() {
        let budget = ChargingBudget(limitTRY: .infinity, spentTRY: -.infinity)

        #expect(budget.limitTRY == 0)
        #expect(budget.spentTRY == 0)
        #expect(budget.ratio == 0)
        #expect(budget.percentText == "—")
    }

    @Test func storeKeepsHighestAmountWithinMonthAndExpiresOldMonth() {
        let defaults = UserDefaults(suiteName: "ChargingBudgetTests.\(UUID().uuidString)")!
        let store = ChargingSpendStore(vin: "TEST-VIN", defaults: defaults)
        let date = Date(timeIntervalSince1970: 1_735_689_600)
        let month = ChargingSpendStore.monthString(date)

        store.record(amountTRY: 1_200, month: month, at: date)
        store.record(amountTRY: 900, month: month, at: date)

        #expect(store.snapshot(for: date)?.amountTRY == 1_200)
        #expect(store.snapshot(for: date.addingTimeInterval(60 * 60 * 24 * 40)) == nil)
    }

    @Test func storeClampsLimitAndTracksNotificationPerMonth() {
        let defaults = UserDefaults(suiteName: "ChargingBudgetTests.\(UUID().uuidString)")!
        let store = ChargingSpendStore(vin: "TEST-VIN", defaults: defaults)

        store.setMonthlyLimit(100_000)
        #expect(store.monthlyLimit() == ChargingBudget.maximumLimitTRY)

        let month = "2026-12"
        #expect(store.lastNotifiedThreshold(for: month) == 0)
        store.markNotified(threshold: 80, month: month)
        #expect(store.lastNotifiedThreshold(for: month) == 80)
        #expect(store.lastNotifiedThreshold(for: "2027-01") == 0)
    }
}
