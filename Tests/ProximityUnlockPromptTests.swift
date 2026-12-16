import XCTest
@testable import ToqdasCore

final class ProximityUnlockPromptTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    func testFirstPromptAlwaysAllowed() {
        XCTAssertTrue(ProximityUnlockPrompt.shouldPrompt(lastPromptAt: nil, now: t0))
    }

    func testPromptsAreThrottled() {
        XCTAssertFalse(ProximityUnlockPrompt.shouldPrompt(lastPromptAt: t0, now: t0.addingTimeInterval(60)))
        XCTAssertTrue(ProximityUnlockPrompt.shouldPrompt(lastPromptAt: t0, now: t0.addingTimeInterval(120)))
    }

    func testPendingRequestExpires() {
        XCTAssertTrue(ProximityUnlockPrompt.isPending(requestedAt: t0, now: t0.addingTimeInterval(30)))
        XCTAssertFalse(ProximityUnlockPrompt.isPending(requestedAt: t0, now: t0.addingTimeInterval(61)))
        XCTAssertFalse(ProximityUnlockPrompt.isPending(requestedAt: nil, now: t0))
    }

    func testDraftHasNoVinInVisibleText() {
        let draft = ProximityUnlockPrompt.draft(vin: "TESTVIN123")
        XCTAssertFalse(draft.title.contains("TESTVIN"))
        XCTAssertFalse(draft.body.contains("TESTVIN"))
    }
}
