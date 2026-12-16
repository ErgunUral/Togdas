// Sunucudan gelen ham şarj durumu metnini kullanıcıya okunur Türkçe etikete çevirir.
// Saf mantık. Bilinmeyen teknik kodlar (ör. CHRGMODE_STANDBY) ham hâlde gösterilmez.

import Foundation

public enum ChargingStateLabel {
    public static let unknown = "Durum bilinmiyor"
    public static let missing = "—"

    public static func text(for raw: String?) -> String {
        guard let raw, !raw.trimmingCharacters(in: .whitespaces).isEmpty else { return missing }
        let lower = raw.lowercased()
        if lower.contains("standby") || lower.contains("waiting") { return "Bekleniyor" }
        if lower.contains("not") { return "Şarj etmiyor" }
        if lower.contains("finish") || lower.contains("complete") { return "Tamamlandı" }
        if lower.contains("charg") { return "Şarj ediyor" }
        if lower.contains("schedule") { return "Planlı" }
        // Teknik kod biçimi (büyük harf, alt çizgi): kullanıcıya gösterilmez.
        if raw.contains("_") || raw == raw.uppercased() { return unknown }
        return raw
    }
}
