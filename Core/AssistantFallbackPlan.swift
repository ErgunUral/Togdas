// Asistan yedek zinciri (saf mantık): deterministik yönlendirici ve durum yedeği
// sonuç vermezse sırayla cihaz içi genel yanıt, sonra (izin verilmişse) web özeti
// denenir; ikisi de yoksa dürüst bir "bilmiyorum" yanıtı döner.
// Web sağlayıcısı ayrı bir arayüzdür. Varsayılanı devre dışıdır: bu durumda hiçbir
// dış istek gönderilmez.

import Foundation

/// Web özeti sağlayıcısı. Sorgu, AssistantQueryScrubber'dan geçmiş metindir.
public protocol AssistantWebSearching: Sendable {
    func summary(for query: String) async -> String?
}

/// Varsayılan sağlayıcı: hiçbir şey yapmaz, dış servise istek göndermez.
public struct DisabledWebSearch: AssistantWebSearching {
    public init() {}
    public func summary(for query: String) async -> String? { nil }
}

public enum AssistantFallbackPlan {
    /// Üretilen yanıt kullanılabilir mi? Boş ya da çok uzun çıktı reddedilir.
    public static let maxAnswerLength = 600

    public static func isUsable(_ answer: String?) -> Bool {
        guard let answer else { return false }
        let trimmed = answer.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed.count <= maxAnswerLength
    }

    /// Yanıt yoksa kullanıcıya gösterilecek dürüst metin.
    public static let honestFallback = "Bu konuda güvenilir bir cevabım yok. Sorunu farklı sözcüklerle sorabilirsin."

    /// Zincirin sonucunu seçer: önce cihaz içi model, sonra web özeti, en sonda dürüst yanıt.
    public static func choose(modelAnswer: String?, webAnswer: String?) -> String {
        if isUsable(modelAnswer) { return modelAnswer!.trimmingCharacters(in: .whitespacesAndNewlines) }
        if isUsable(webAnswer) { return webAnswer!.trimmingCharacters(in: .whitespacesAndNewlines) }
        return honestFallback
    }
}
