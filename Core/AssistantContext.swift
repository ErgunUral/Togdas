// Asistan konuşma bağlamı (saf mantık). Son durum konusunu ve son yanıtı tutar; kısa
// devam cümlelerini ("peki ya", "bir de", "tekrar söyle") bu bağlamla çözer.
// Bağlam, kısa ve açık devam cümleleriyle sınırlıdır; yeni bir soru bağlamla
// değiştirilmez ve komut üretmez.

import Foundation

struct AssistantContext: Equatable {
    private(set) var lastTopic: VoiceStatusTopic?
    private(set) var lastAnswer: String?

    /// Bir yanıttan sonra bağlamı günceller. Yalnızca durum sorgularının konusu saklanır.
    mutating func record(route: AssistantRoute, answer: String) {
        lastAnswer = answer
        if case .query(.status(let topic)) = route {
            lastTopic = topic
        }
    }

    mutating func recordTopic(_ topic: VoiceStatusTopic, answer: String) {
        lastTopic = topic
        lastAnswer = answer
    }
}

enum AssistantFollowUp: Equatable {
    case repeatLast
    case sameTopic(VoiceStatusTopic)

    /// Kısa bir devam cümlesiyse çözer; değilse nil. Yeni, içerikli sorular nil döner.
    static func resolve(_ raw: String, context: AssistantContext) -> AssistantFollowUp? {
        let text = VoiceCommandParser.normalize(raw)
        let words = text.split(separator: " ").map(String.init)

        if isRepeatRequest(text), context.lastAnswer != nil {
            return .repeatLast
        }
        // Yalnızca çok kısa devam cümleleri: "peki", "peki ya", "bir de", "bunu", "onu".
        if words.count <= 3, isContinuation(text), let topic = context.lastTopic {
            return .sameTopic(topic)
        }
        return nil
    }

    private static func isRepeatRequest(_ text: String) -> Bool {
        ["tekrar", "bir daha", "yine soyle", "ne demistin", "tekrarla"].contains { text.contains($0) }
    }

    private static func isContinuation(_ text: String) -> Bool {
        let markers = ["peki", "bir de", "onu", "bunu", "ya peki"]
        if text == "ya" { return true }
        return markers.contains { text.contains($0) }
    }
}
