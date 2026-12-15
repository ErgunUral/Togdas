import XCTest
@testable import ToqdasCore

final class AssistantContextTests: XCTestCase {
    private func context(topic: VoiceStatusTopic?, answer: String?) -> AssistantContext {
        var c = AssistantContext()
        if let topic, let answer { c.recordTopic(topic, answer: answer) }
        else if let answer { c.record(route: .clarify(reason: .unknown), answer: answer) }
        return c
    }

    func testRepeatRequestUsesLastAnswer() {
        let c = context(topic: .battery, answer: "Batarya yüzde 54.")
        XCTAssertEqual(AssistantFollowUp.resolve("tekrar söyler misin", context: c), .repeatLast)
        XCTAssertEqual(AssistantFollowUp.resolve("bir daha", context: c), .repeatLast)
    }

    func testShortContinuationUsesLastTopic() {
        let c = context(topic: .range, answer: "Menzil 194 kilometre.")
        XCTAssertEqual(AssistantFollowUp.resolve("peki ya", context: c), .sameTopic(.range))
        XCTAssertEqual(AssistantFollowUp.resolve("bir de", context: c), .sameTopic(.range))
    }

    func testNoContextMeansNoFollowUp() {
        let c = AssistantContext()
        XCTAssertNil(AssistantFollowUp.resolve("peki ya", context: c))
        XCTAssertNil(AssistantFollowUp.resolve("tekrar söyle", context: c))
    }

    func testNewQuestionIsNotAFollowUp() {
        let c = context(topic: .battery, answer: "Batarya yüzde 54.")
        XCTAssertNil(AssistantFollowUp.resolve("arabayı kilitle", context: c))
        XCTAssertNil(AssistantFollowUp.resolve("bugün hava nasıl", context: c))
    }

    func testRecordKeepsTopicOnlyForStatusQueries() {
        var c = AssistantContext()
        c.record(route: .query(.status(.locks)), answer: "Kapılar kilitli.")
        XCTAssertEqual(c.lastTopic, .locks)
        c.record(route: .clarify(reason: .unknown), answer: "Anlayamadım.")
        XCTAssertEqual(c.lastTopic, .locks)
        XCTAssertEqual(c.lastAnswer, "Anlayamadım.")
    }
}
