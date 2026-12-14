// Asistan'ın son soru-yanıt geçmişi (saf mantık). En yeni başta; sınırlı boyutlu.

import Foundation

struct AssistantExchange: Equatable, Identifiable {
    let id: UUID
    let question: String
    let answer: String
    let at: Date
}

struct AssistantHistory: Equatable {
    static let defaultLimit = 5
    private(set) var items: [AssistantExchange] = []
    let limit: Int

    init(limit: Int = AssistantHistory.defaultLimit) {
        self.limit = max(1, limit)
    }

    mutating func add(question: String, answer: String, at date: Date = Date()) {
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        items.insert(AssistantExchange(id: UUID(), question: trimmed, answer: answer, at: date), at: 0)
        if items.count > limit {
            items.removeLast(items.count - limit)
        }
    }
}
