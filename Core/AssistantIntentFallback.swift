// Dil modeli yedeğinin güvenlik kuralları (saf mantık). Model yalnızca deterministik
// yönlendiricinin anlamadığı cümlelerde devreye girer ve yalnızca salt okunur durum
// konularından birini önerebilir. Komut önerisi ya da bilinmeyen bir değer reddedilir.

import Foundation

enum AssistantIntentFallback {
    /// Yedek denenebilir mi? Yalnızca "anlayamadım" durumunda; çoklu eylem sorulur, komut verilmez.
    static func shouldAttempt(route: AssistantRoute) -> Bool {
        if case .clarify(reason: .unknown) = route { return true }
        return false
    }

    /// Modelin çıktısını salt okunur konuya çevirir. Yalnızca VoiceStatusTopic değerleri kabul edilir.
    static func statusTopic(fromModelOutput raw: String) -> VoiceStatusTopic? {
        VoiceStatusTopic(rawValue: raw.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}
