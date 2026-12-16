// Apple Foundation Models ile yedek niyet önerisi. Model, yalnızca salt okunur durum
// konularından (ya da "yok") bir değer seçebilir: guided generation çıktıyı bu kapalı
// kümeyle sınırlar ve AssistantIntentFallback ayrıca doğrular. Komut üretmez.

import Foundation
import FoundationModels

@available(iOS 26.0, *)
@Generable
enum StatusChoice: String, CaseIterable {
    case battery
    case range
    case locks
    case trunk
    case windows
    case climate
    case charging
    case tirePressure
    case outsideTemperature
    case odometer
    case auxiliaryBattery
    case noTopic = "none"
}

@available(iOS 26.0, *)
@Generable
struct StatusPick {
    @Guide(description: "Kullanıcının sorduğu araç durumu konusu; soru bir durum sorgusu değilse none")
    var topic: StatusChoice
}

@available(iOS 26.0, *)
enum IntentFallbackModel {
    static let instructions = """
    Kullanıcının Türkçe cümlesi bir araç durumu sorusuysa en uygun konuyu seç.
    Değilse none seç. Komut verme; yalnızca verilen konular arasından seç.
    """

    static func statusTopic(for text: String) async -> VoiceStatusTopic? {
        guard case .available = SystemLanguageModel.default.availability else { return nil }
        let session = LanguageModelSession(instructions: instructions)
        do {
            let response = try await session.respond(to: text, generating: StatusPick.self,
                                                     options: GenerationOptions(temperature: 0))
            return AssistantIntentFallback.statusTopic(fromModelOutput: response.content.topic.rawValue)
        } catch {
            return nil
        }
    }

    static let generalInstructions = """
    Kullanıcının Türkçe sorusuna kısa ve doğru bir yanıt ver (en fazla üç cümle).
    Emin değilsen "Bu konuda emin değilim" de. Araç komutu verme, eylem önerme,
    kişisel bilgi isteme.
    """

    /// Genel soru için cihaz içi yanıt. Model yoksa ya da hata olursa nil döner.
    static func generalAnswer(for query: String) async -> String? {
        guard case .available = SystemLanguageModel.default.availability else { return nil }
        let session = LanguageModelSession(instructions: generalInstructions)
        do {
            let response = try await session.respond(to: query, options: GenerationOptions(temperature: 0.2))
            return response.content
        } catch {
            return nil
        }
    }
}
