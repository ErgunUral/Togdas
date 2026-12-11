import XCTest
@testable import ToqdasCore

final class LockFlickerFilterTests: XCTestCase {
    func testSingleUnknownPowerFlipIsHeldThenDropped() {
        var f = LockFlickerFilter()
        // 18:09:50 açık(2), 18:09:52 Kilitli(1) power=bilinmiyor(0), 18:09:54 açık(2)
        XCTAssertEqual(f.decide(previousLocked: 2, newLocked: 1, powerState: 0, commandPending: false), .hold(previousLocked: 2))
        XCTAssertEqual(f.decide(previousLocked: 2, newLocked: 2, powerState: 2, commandPending: false), .accept)
        XCTAssertNil(f.candidate)
    }

    func testRepeatedChangeIsAccepted() {
        var f = LockFlickerFilter()
        XCTAssertEqual(f.decide(previousLocked: 2, newLocked: 1, powerState: 0, commandPending: false), .hold(previousLocked: 2))
        XCTAssertEqual(f.decide(previousLocked: 2, newLocked: 1, powerState: 0, commandPending: false), .accept)
    }

    func testKnownPowerPendingCommandOrFirstReadingAcceptImmediately() {
        var f = LockFlickerFilter()
        XCTAssertEqual(f.decide(previousLocked: 2, newLocked: 1, powerState: 4, commandPending: false), .accept)
        XCTAssertEqual(f.decide(previousLocked: 2, newLocked: 1, powerState: 0, commandPending: true), .accept)
        XCTAssertEqual(f.decide(previousLocked: nil, newLocked: 1, powerState: 0, commandPending: false), .accept)
    }
}
