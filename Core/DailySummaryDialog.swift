// Günlük özet intent'inin (Siri / Kısayollar) sesli ve metin yanıtı. Saf mantık.
// Yanıt yalnızca cihazdaki olaylardan üretilir; boş ya da model yoksa uydurma yok.

import Foundation

public enum DailySummaryDialog {
    public static let noEvents = "Bugün için özetlenecek olay yok."
    public static let modelUnavailable = "Bu cihazda Apple Intelligence özeti kullanılamıyor. Özet için iPhone'da Apple Intelligence açık ve iOS 26 ya da üzeri olmalı."
    public static let maxSpokenCharacters = 400

    /// Yanıt metni. `summary` nil ise model yanıt vermedi (ya da desteklenmiyor).
    public static func text(for built: DailySummaryInput.Built, summary: String?) -> String {
        if built.isEmpty { return noEvents }
        guard let summary else { return modelUnavailable }
        let trimmed = summary.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return modelUnavailable }
        if trimmed.count > maxSpokenCharacters {
            return String(trimmed.prefix(maxSpokenCharacters)) + "…"
        }
        return trimmed
    }
}
