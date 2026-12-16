// Arka planda yakınlık algılandığında kullanıcıya "kapıyı açmak için uygulamayı açıp
// doğrula" bildirimi göndermenin kuralları (saf mantık). Bildirim komut göndermez; kapı
// yalnızca uygulama ön plana gelip kullanıcı doğrulaması yapıldıktan sonra açılır.

import Foundation

enum ProximityUnlockPrompt {
    /// Bekleyen açma isteği bu süre içinde uygulama açılırsa işlenir.
    static let requestWindow: TimeInterval = 60
    /// Aynı araç için bildirimler arasındaki en kısa süre (spam engeli).
    static let minimumInterval: TimeInterval = 120

    static func shouldPrompt(lastPromptAt: Date?, now: Date) -> Bool {
        guard let lastPromptAt else { return true }
        return now.timeIntervalSince(lastPromptAt) >= minimumInterval
    }

    static func isPending(requestedAt: Date?, now: Date) -> Bool {
        guard let requestedAt else { return false }
        let elapsed = now.timeIntervalSince(requestedAt)
        return elapsed >= 0 && elapsed <= requestWindow
    }

    static func draft(vin: String) -> NotificationPoster.Draft {
        NotificationPoster.Draft(
            identifier: "proximity-unlock-prompt-\(vin)",
            title: "Kapıyı açabilirim",
            body: "Yakınlık algılandı. Açmak için Toqdas'ı açıp Face ID ile doğrula."
        )
    }
}
