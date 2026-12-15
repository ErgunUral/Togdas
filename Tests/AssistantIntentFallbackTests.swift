import XCTest
@testable import ToqdasCore

final class AssistantIntentFallbackTests: XCTestCase {
    func testAcceptsOnlyReadOnlyStatusTopics() {
        XCTAssertEqual(AssistantIntentFallback.statusTopic(fromModelOutput: "battery"), .battery)
        XCTAssertEqual(AssistantIntentFallback.statusTopic(fromModelOutput: " locks "), .locks)
        XCTAssertEqual(AssistantIntentFallback.statusTopic(fromModelOutput: "auxiliaryBattery"), .auxiliaryBattery)
    }

    func testRejectsCommandsAndUnknownValues() {
        XCTAssertNil(AssistantIntentFallback.statusTopic(fromModelOutput: "lock"))
        XCTAssertNil(AssistantIntentFallback.statusTopic(fromModelOutput: "unlock"))
        XCTAssertNil(AssistantIntentFallback.statusTopic(fromModelOutput: "trunkOpen"))
        XCTAssertNil(AssistantIntentFallback.statusTopic(fromModelOutput: "noTopic"))
        XCTAssertNil(AssistantIntentFallback.statusTopic(fromModelOutput: ""))
    }

    func testAttemptOnlyWhenUnknown() {
        XCTAssertTrue(AssistantIntentFallback.shouldAttempt(route: .clarify(reason: .unknown)))
        XCTAssertFalse(AssistantIntentFallback.shouldAttempt(route: .clarify(reason: .multipleActions)))
        XCTAssertFalse(AssistantIntentFallback.shouldAttempt(route: .action(.lock)))
        XCTAssertFalse(AssistantIntentFallback.shouldAttempt(route: .query(.status(.battery))))
    }
}
