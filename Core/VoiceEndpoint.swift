// Konuşma bitişi (uç nokta) kararı (saf mantık). Kayıt, kullanıcı konuşmayı bitirip kısa bir
// süre sessiz kalınca kapanır; hiç konuşulmazsa daha erken bırakılır. Sınırlar ses seviyesi
// ölçümüne göre çağıran tarafta hesaplanır; burada yalnızca zaman kuralı vardır.

import Foundation

enum VoiceEndpoint {
    /// Konuşma başladıktan sonra bu kadar sessizlik, cümlenin bittiği anlamına gelir.
    static let silenceAfterSpeech: TimeInterval = 1.2
    /// Hiç konuşma algılanmadan bu süre geçerse kayıt boşuna açık kalmaz.
    static let maxWaitForSpeech: TimeInterval = 6

    static func shouldStop(startedAt: Date, firstVoice: Date?, lastVoice: Date?, now: Date) -> Bool {
        guard let firstVoice, let lastVoice else {
            return now.timeIntervalSince(startedAt) >= maxWaitForSpeech
        }
        _ = firstVoice
        return now.timeIntervalSince(lastVoice) >= silenceAfterSpeech
    }
}
