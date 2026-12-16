import XCTest
@testable import ToqdasCore

final class ProximityEventLogTests: XCTestCase {
    func testNewestFirstAndLimited() {
        var log = ProximityEventLog()
        for i in 0..<(ProximityEventLog.limit + 5) {
            log.add(.approach, detail: "olay \(i)")
        }
        XCTAssertEqual(log.events.count, ProximityEventLog.limit)
        XCTAssertEqual(log.events.first?.detail, "olay \(ProximityEventLog.limit + 4)")
    }

    func testRecentReturnsRequestedCount() {
        var log = ProximityEventLog()
        log.add(.unlockSent, detail: "a")
        log.add(.lockSent, detail: "b")
        log.add(.denied, detail: "c")
        XCTAssertEqual(log.recent(2).map(\.detail), ["c", "b"])
        XCTAssertEqual(log.recent(0).count, 0)
    }

    func testRoundTripPersistence() throws {
        var log = ProximityEventLog()
        log.add(.paused, detail: "1 saat")
        let data = try JSONEncoder().encode(log)
        let decoded = try JSONDecoder().decode(ProximityEventLog.self, from: data)
        XCTAssertEqual(decoded.events.first?.kind, .paused)
        XCTAssertEqual(decoded.events.first?.detail, "1 saat")
    }
}
