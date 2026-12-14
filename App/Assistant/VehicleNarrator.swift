// Araç özetini cihaz içi Apple Foundation Models ile doğal Türkçeye çevirir.
// Model yalnızca verilen satırları kullanır; çıktı VehicleNarrationGuard'dan geçer.
// Model kullanılamazsa nil döner ve kural tabanlı yanıt kullanılır.

import Foundation
import FoundationModels

@available(iOS 26.0, *)
enum VehicleNarrator {
    static let instructions = """
    Sen bir araç asistanısın. Yalnızca kullanıcının verdiği 'Araç verisi' satırlarındaki bilgileri kullan.
    Değeri 'bilinmiyor' olan alanları tahmin etme; bunları 'bilinmiyor' diye belirt.
    Sayıları verildiği gibi aynen kullan. Yeni sayı, öneri veya komut ekleme.
    Kısa ve sade Türkçe konuş, en fazla altı cümle.
    """

    static func narrate(_ facts: VehicleFacts) async -> String? {
        guard case .available = SystemLanguageModel.default.availability else { return nil }
        let session = LanguageModelSession(instructions: instructions)
        do {
            let response = try await session.respond(to: "Araç verisi:\n" + VehicleDetailSummary.modelPrompt(facts))
            let text = response.content
            return VehicleNarrationGuard.accepts(text, facts: facts) ? text : nil
        } catch {
            return nil
        }
    }
}
