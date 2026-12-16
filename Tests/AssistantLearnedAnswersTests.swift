import XCTest
@testable import ToqdasCore

final class AssistantLearnedAnswersTests: XCTestCase {
    func testLearnsAndRecallsSameQuestionIgnoringCaseAndPunctuation() {
        var book = AssistantLearnedAnswers()
        book.learn(question: "Türkiye'nin başkenti neresi?", answer: "Ankara.")
        XCTAssertEqual(book.answer(for: "türkiye'nin  BAŞKENTİ neresi"), "Ankara.")
    }

    func testSameQuestionUpdatesAnswerInsteadOfDuplicating() {
        var book = AssistantLearnedAnswers()
        book.learn(question: "Ay kaç gram", answer: "Eski")
        book.learn(question: "ay kaç gram", answer: "Yeni")
        XCTAssertEqual(book.items.count, 1)
        XCTAssertEqual(book.answer(for: "Ay kaç gram"), "Yeni")
    }

    func testRejectsUnusableAnswers() {
        var book = AssistantLearnedAnswers()
        book.learn(question: "soru", answer: "   ")
        book.learn(question: "soru", answer: String(repeating: "a", count: AssistantFallbackPlan.maxAnswerLength + 1))
        XCTAssertTrue(book.items.isEmpty)
    }

    func testStoredQuestionIsScrubbed() {
        var book = AssistantLearnedAnswers()
        book.learn(question: "06 FFR 757 plakalı araç ne zaman yıkanır", answer: "Bilgi bulunamadı.")
        XCTAssertFalse(book.items.first?.question.contains("FFR") ?? true)
    }

    func testCapacityDropsOldest() {
        var book = AssistantLearnedAnswers()
        for index in 0...AssistantLearnedAnswers.capacity {
            book.learn(question: "soru \(index)", answer: "cevap \(index)")
        }
        XCTAssertEqual(book.items.count, AssistantLearnedAnswers.capacity)
        XCTAssertNil(book.answer(for: "soru 0"))
    }

    func testRemoveAndClear() {
        var book = AssistantLearnedAnswers()
        book.learn(question: "a soru", answer: "a cevap")
        book.learn(question: "b soru", answer: "b cevap")
        book.remove(id: book.items[0].id)
        XCTAssertEqual(book.items.count, 1)
        book.clear()
        XCTAssertTrue(book.items.isEmpty)
    }

    func testPersistenceRoundTrip() {
        let suite = UserDefaults(suiteName: "learned-tests-\(UUID().uuidString)")!
        var book = AssistantLearnedAnswers()
        book.learn(question: "kalıcı soru", answer: "kalıcı cevap")
        AssistantLearnedStore.save(book, suite)
        XCTAssertEqual(AssistantLearnedStore.load(suite).answer(for: "kalıcı soru"), "kalıcı cevap")
    }
}
