import XCTest
@testable import ToqdasCore

final class ConnectionCostLedgerTests: XCTestCase {
    private func ledger() -> ConnectionCostLedger {
        let d = UserDefaults(suiteName: "cost.\(UUID().uuidString)")!
        return ConnectionCostLedger(defaults: d)
    }

    func testEmptyIsDashNotZero() {
        XCTAssertNil(ledger().last24h())
        XCTAssertEqual(ConnectionCostLedger.text(nil), "Son 24 saat: —")
    }

    func testCountsAndDropsOld() {
        let l = ledger()
        let now = Date(timeIntervalSince1970: 1_000 * 3600 + 10)
        l.noteSession(at: now.addingTimeInterval(-30 * 3600), background: true) // 24 sa dışı
        for _ in 0..<60 { l.noteSession(at: now, background: true) }
        l.noteSession(at: now.addingTimeInterval(-3600), background: false)
        let s = l.last24h(now: now)
        XCTAssertEqual(s, .init(sessions: 61, background: 60, busiestHourSessions: 60, coveredHours: 2))
        XCTAssertEqual(ConnectionCostLedger.text(s), "Son 2 saat: 61 bağlantı (arka planda 60) · saatte ort. 30,5 · en yoğun saat 60")
    }
}
