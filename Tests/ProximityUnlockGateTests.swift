import XCTest
@testable import ToqdasCore

final class ProximityUnlockGateTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    func testBackgroundNeverPromptsForAuth() {
        XCTAssertFalse(ProximityUnlockGate.canPromptForAuth(appActive: false))
        XCTAssertTrue(ProximityUnlockGate.canPromptForAuth(appActive: true))
    }

    func testPendingResumeRequiresForegroundAndWindow() {
        XCTAssertTrue(ProximityUnlockGate.canResumePending(requestedAt: t0, appActive: true,
                                                           now: t0.addingTimeInterval(30)))
        // Arka planda bekleyen istek işlenmez.
        XCTAssertFalse(ProximityUnlockGate.canResumePending(requestedAt: t0, appActive: false,
                                                            now: t0.addingTimeInterval(30)))
        // Süre dolmuşsa işlenmez.
        XCTAssertFalse(ProximityUnlockGate.canResumePending(requestedAt: t0, appActive: true,
                                                            now: t0.addingTimeInterval(120)))
        XCTAssertFalse(ProximityUnlockGate.canResumePending(requestedAt: nil, appActive: true, now: t0))
    }
}
