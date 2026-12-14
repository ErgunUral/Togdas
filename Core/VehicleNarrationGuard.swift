// Dil modeli anlatımının güvenlik kapısı (saf mantık). Model çıktısındaki her
// sayı, araç özetindeki bir sayıyla eşleşmek zorunda; eşleşmeyen sayı ya da
// kimlik bilgisi (plaka, VIN) varsa anlatım reddedilir ve kural tabanlı yanıt kullanılır.

import Foundation

enum VehicleNarrationGuard {
    static let maximumLength = 900

    static func accepts(_ narration: String, facts: VehicleFacts) -> Bool {
        let trimmed = narration.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= maximumLength else { return false }

        let lowered = VoiceCommandParser.normalize(trimmed)
        if lowered.contains("vin") || lowered.contains("plaka") { return false }

        let allowed = SettingsNumbers.values(in: VehicleDetailSummary.text(facts))
        for value in SettingsNumbers.values(in: trimmed) {
            guard allowed.contains(where: { abs($0 - value) <= 0.5 }) else { return false }
        }
        return true
    }
}

/// Metindeki sayısal değerleri (ondalık virgül/nokta destekli) Double olarak çıkarır.
enum SettingsNumbers {
    static func values(in text: String) -> [Double] {
        AssistantSettingsParser.numbers(in: text)
    }
}
