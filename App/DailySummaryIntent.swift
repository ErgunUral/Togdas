// Günlük özet niyeti (Siri / Kısayollar). Salt okunur: araç komutu göndermez,
// BLE bağlantısı kurmaz. Özet cihaz içinde üretilir; desteklenmeyen cihazda
// bunu açıkça söyler. Kısayol ifadesi eklenmedi (uygulamanın App Shortcut
// sınırı 10'a dolu); niyet Kısayollar uygulamasında görünür.

import AppIntents
import Foundation

struct DailySummaryIntent: AppIntent {
    static let title: LocalizedStringResource = "Günlük özet"
    static let description = IntentDescription(
        "Bugünkü araç ve bağlantı olaylarını cihaz içinde özetler; hiçbir komut göndermez."
    )
    static let openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let entries = BLEDiagnosticStore.load().map {
            DailySummaryInput.Entry(date: $0.timestamp, message: $0.message)
        }
        let built = DailySummaryInput.build(entries, now: Date())
        var summary: String?
        if !built.isEmpty, #available(iOS 26.0, *) {
            summary = await DailySummaryModel.summarize(built)
        }
        let text = DailySummaryDialog.text(for: built, summary: summary)
        return .result(dialog: IntentDialog(stringLiteral: text))
    }
}
