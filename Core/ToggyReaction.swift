// Toggy'nin anlık tepkisi: yanıtın içeriğine göre kısa süre gösterilen mimik.
// Saf mantık; görünüm katmanı (ToggyView) bu değerleri çizer. Tepki seçilemezse
// (nil) yüz, mevcut duruma (dinleme, düşünme, konuşma) göre çizilir.

import Foundation

public enum ToggyReaction: String, CaseIterable, Sendable {
    /// Başarılı bilgi ya da onay: gülümseme genişler, gözler kısılır.
    case happy
    /// Anlaşılamadı ya da emin değil: kaşlar asimetrik, ağız eğri.
    case confused
    /// Olumsuz sonuç (veri yok, hata): kaşlar içe, somurtma.
    case sad
    /// Dikkat gerektiren uyarı: gözler açılır, kaşlar kalkar.
    case attentive

    /// Tepkinin ekranda kalma süresi (saniye).
    public var holdSeconds: Double { 2.2 }
}

public enum ToggyReactionPicker {
    /// Yanıt metninden tepki seçer. Sıra önemli: belirsizlik, olumsuzluk, uyarı, onay.
    public static func reaction(forAnswer answer: String) -> ToggyReaction? {
        let text = answer.lowercased()
        if contains(text, ["anlayamadım", "emin değilim", "bilmiyorum", "güvenilir bir cevabım yok"]) {
            return .confused
        }
        if contains(text, ["bulunamadı", "ulaşılamadı", "bağlanamadı", "hata", "veri yok"]) {
            return .sad
        }
        if contains(text, ["dikkat", "uyarı", "kritik", "kaçak"]) {
            return .attentive
        }
        if contains(text, ["doğrulandı", "tamam", "ayarlandı", "kaydedildi"]) {
            return .happy
        }
        return nil
    }

    private static func contains(_ text: String, _ needles: [String]) -> Bool {
        needles.contains { text.contains($0) }
    }
}
