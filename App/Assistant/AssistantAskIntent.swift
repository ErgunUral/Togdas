// Siri / Kısayollar için "Toqdas'a sor" niyeti. Uygulamayı açmaz; son kaydedilmiş araç
// verisi ve yerel planlama/özet bilgisiyle yanıtlar. Yanıtı Siri kendi sesiyle okur.
// Komut göndermez.

import AppIntents
import Foundation

struct AssistantAskIntent: AppIntent {
    static let title: LocalizedStringResource = "Toqdas'a sor"
    static let description = IntentDescription(
        "Araç hakkında soru sorar; son kaydedilen veriyle yanıtlar. Komut göndermez."
    )
    static let openAppWhenRun: Bool = false

    @Parameter(title: "Soru", requestValueDialog: "Ne sormak istersin?")
    var question: String

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let text = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            return .result(dialog: "Bir soru söylemedin.")
        }
        let answer: String
        if AssistantWeeklyQuery.isWeeklyQuery(text) {
            answer = GaragePreferences().selectedVin.map { AssistantWeekly.answer(vin: $0) }
                ?? "Araç seçili değil. Toqdas'ı açıp bir araç seçin."
        } else if AssistantPlanQuery.isPlanQuery(text) {
            answer = AssistantPlanner.answer(for: text)
        } else {
            let data = VehicleWidgetSnapshotStore.load().map {
                HeadlessVehicleData(batteryPercent: $0.batteryPercent, rangeKM: $0.rangeKM,
                                    locked: $0.locked, auxiliaryBatteryPercent: $0.auxiliaryBatteryPercent,
                                    savedAt: $0.savedAt)
            }
            answer = AssistantHeadlessAnswer.text(for: text, data: data, now: Date())
        }
        return .result(dialog: IntentDialog(stringLiteral: answer))
    }
}
