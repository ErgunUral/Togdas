// Yakınlıkla kilit açma kapısının kuralları (saf mantık). Kimlik doğrulama penceresi
// yalnızca ön planda açılabilir; arka planda kapı açılmaz. Bekleyen istek yalnızca süresi
// dolmadan ve uygulama öne geldiğinde işlenir. Görünüm modeli bu kararları kullanır.

import Foundation

enum ProximityUnlockGate {
    /// Kimlik doğrulama penceresi açılabilir mi? Yalnızca ön planda.
    static func canPromptForAuth(appActive: Bool) -> Bool {
        appActive
    }

    /// Bekleyen açma isteği şimdi işlenebilir mi? Ön planda ve süre içinde olmalı.
    static func canResumePending(requestedAt: Date?, appActive: Bool, now: Date) -> Bool {
        appActive && ProximityUnlockPrompt.isPending(requestedAt: requestedAt, now: now)
    }
}
