// Asistan niyetleri (Siri / Kısayollar). Salt okunur: araç komutu göndermez,
// BLE bağlantısı kurmaz, uygulamayı açmaz. Cümle (AppShortcut) eklenmedi;
// uygulamanın App Shortcut sınırı (10) dolu. Kısayollar uygulamasında görünür.

import AppIntents
import Foundation

struct AssistantPlanIntent: AppIntent {
    static let title: LocalizedStringResource = "Şarj planı"
    static let description = IntentDescription(
        "Son araç verisine göre en ucuz şarj başlangıcını söyler. Komut göndermez."
    )
    static let openAppWhenRun: Bool = false

    @Parameter(title: "Yola çıkış saati (isteğe bağlı)", description: "Örn: yarın 08:00")
    var departure: String?

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let text = departure.map { "şarjı ne zaman başlatmalıyım \($0)" } ?? "şarjı ne zaman başlatmalıyım"
        return .result(dialog: IntentDialog(stringLiteral: AssistantPlanner.answer(for: text)))
    }
}

struct AssistantWeeklyIntent: AppIntent {
    static let title: LocalizedStringResource = "Haftalık özet"
    static let description = IntentDescription(
        "Son 7 günün sürüş ve şarj özetini söyler. Enerji ve maliyet tahminidir. Komut göndermez."
    )
    static let openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let vin = GarageModel.shared.selectedVin else {
            return .result(dialog: "Araç seçili değil. Toqdas'ı açıp bir araç seçin.")
        }
        return .result(dialog: IntentDialog(stringLiteral: AssistantWeekly.answer(vin: vin)))
    }
}
