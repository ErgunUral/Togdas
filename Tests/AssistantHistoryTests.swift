import XCTest
@testable import ToqdasCore

final class AssistantHistoryTests: XCTestCase {
    func testKeepsNewestFirstWithinLimit() {
        var history = AssistantHistory(limit: 3)
        for i in 1...5 {
            history.add(question: "soru \(i)", answer: "yanıt \(i)")
        }
        XCTAssertEqual(history.items.count, 3)
        XCTAssertEqual(history.items.first?.question, "soru 5")
        XCTAssertEqual(history.items.last?.question, "soru 3")
    }

    func testIgnoresEmptyQuestion() {
        var history = AssistantHistory()
        history.add(question: "   ", answer: "x")
        XCTAssertTrue(history.items.isEmpty)
    }

    func testLimitIsAtLeastOne() {
        var history = AssistantHistory(limit: 0)
        history.add(question: "a", answer: "1")
        history.add(question: "b", answer: "2")
        XCTAssertEqual(history.items.map(\.question), ["b"])
    }
}
