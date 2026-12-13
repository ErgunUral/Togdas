// Cihaz içi özet modeli (Apple Intelligence / Foundation Models). iOS 26+ ve
// Apple Intelligence açık cihazlarda çalışır; diğerlerinde nil döner.
// Girdi DailySummaryInput'tan gelir; metin dışarı gönderilmez.

import FoundationModels

@available(iOS 26.0, *)
enum DailySummaryModel {
    /// Özet metni ya da model yoksa / yanıt vermediyse nil.
    static func summarize(_ built: DailySummaryInput.Built) async -> String? {
        guard !built.isEmpty else { return nil }
        guard case .available = SystemLanguageModel.default.availability else { return nil }
        do {
            let session = LanguageModelSession(instructions: DailySummaryInput.instructions)
            let response = try await session.respond(to: DailySummaryInput.prompt(for: built))
            return response.content
        } catch {
            return nil
        }
    }
}
