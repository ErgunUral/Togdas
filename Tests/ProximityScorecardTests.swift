import XCTest
@testable import ToqdasCore

final class ProximityScorecardTests: XCTestCase {
    private func card() -> ProximityScorecard {
        ProximityScorecard(defaults: UserDefaults(suiteName: "score.\(UUID().uuidString)")!)
    }

    func testEmptyIsDash() {
        XCTAssertEqual(ProximityScorecard.text(card().summary()), "Son 7 gün: —")
    }

    func testSummaryMedianAndTopMiss() {
        let c = card(); let now = Date()
        c.note(.unlockSent, latencyMs: 3000, at: now)
        c.note(.unlockSent, latencyMs: 1200, at: now)
        c.note(.unlockSent, latencyMs: 9000, at: now)
        c.note(.waitingFarBaseline, at: now)
        c.note(.waitingFarBaseline, at: now)
        c.note(.alreadyOpen, at: now)
        c.note(.unlockSent, latencyMs: 500, at: now.addingTimeInterval(-8 * 86_400)) // eski, düşer
        XCTAssertEqual(ProximityScorecard.text(c.summary(now: now)),
                       "Son 7 gün: 6 yaklaşma · 3 açma · ortanca süre 3,0 sn · en sık kaçırma: önce uzaklaşma görülmedi")
    }
}
