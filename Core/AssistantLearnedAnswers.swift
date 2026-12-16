// Asistanın öğrendiği yanıtlar: yalnızca cihazda, yalnızca soru ve cevap olarak tutulur.
// Genel sorulara cihaz içi model ya da web özeti ile verilen (başarılı) yanıtlar buraya
// kaydedilir; aynı soru tekrar geldiğinde kayıttaki yanıt kullanılır. Dış servise hiçbir
// şey gönderilmez. Kayıt sınırlıdır ve kullanıcı tek tek ya da tümünü silebilir.

import Foundation

public struct AssistantLearnedAnswer: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public let question: String
    public let answer: String
    public let savedAt: Date
}

public struct AssistantLearnedAnswers: Codable, Equatable, Sendable {
    /// En fazla bu kadar kayıt tutulur; en eski olan ilk silinir.
    public static let capacity = 200
    public private(set) var items: [AssistantLearnedAnswer] = []

    public init() {}

    /// Soru karşılaştırması için: küçük harf (Türkçe), fazla boşluk ve noktalama atılır.
    public static func normalize(_ question: String) -> String {
        let lowered = question.lowercased(with: Locale(identifier: "tr_TR"))
        let allowed = lowered.unicodeScalars.map { CharacterSet.alphanumerics.contains($0) ? Character($0) : " " }
        return String(allowed).split(separator: " ").joined(separator: " ")
    }

    /// Soruya kayıtlı yanıt varsa döner.
    public func answer(for question: String) -> String? {
        let key = Self.normalize(question)
        guard !key.isEmpty else { return nil }
        return items.last { Self.normalize($0.question) == key }?.answer
    }

    /// Yanıt kullanılabilir ise kaydeder. Aynı soru varsa yanıtını günceller.
    public mutating func learn(question: String, answer: String, at date: Date = Date()) {
        let key = Self.normalize(question)
        let trimmed = answer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty, AssistantFallbackPlan.isUsable(trimmed) else { return }
        items.removeAll { Self.normalize($0.question) == key }
        items.append(AssistantLearnedAnswer(id: UUID(),
                                            question: AssistantQueryScrubber.scrub(question),
                                            answer: AssistantQueryScrubber.scrub(trimmed),
                                            savedAt: date))
        if items.count > Self.capacity {
            items.removeFirst(items.count - Self.capacity)
        }
    }

    public mutating func remove(id: UUID) {
        items.removeAll { $0.id == id }
    }

    public mutating func clear() {
        items.removeAll()
    }
}

/// Kaydın cihaz içi saklanması (UserDefaults). Dış servise hiçbir şey gönderilmez.
public enum AssistantLearnedStore {
    public static let key = "toqq.learned.v1"

    public static func load(_ defaults: UserDefaults = .standard) -> AssistantLearnedAnswers {
        guard let data = defaults.data(forKey: key),
              let book = try? JSONDecoder().decode(AssistantLearnedAnswers.self, from: data) else {
            return AssistantLearnedAnswers()
        }
        return book
    }

    public static func save(_ book: AssistantLearnedAnswers, _ defaults: UserDefaults = .standard) {
        guard let data = try? JSONEncoder().encode(book) else { return }
        defaults.set(data, forKey: key)
    }
}
