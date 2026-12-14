// Asistan şarj planı sorgusu (Faz 2). Saf mantık: sorgu algılama ve yanıt metni.
// Tarife ve fiyat kullanıcı varsayımıdır; ekran katmanı bunları UserDefaults'tan okur.

import Foundation

public enum AssistantPlanQuery {
    /// "Şarjı ne zaman başlatmalıyım", "ucuz şarj", "şarj planla" gibi sorgular.
    public static func isPlanQuery(_ raw: String) -> Bool {
        let text = VoiceCommandParser.normalize(raw)
        guard text.contains("sarj") else { return false }
        return text.contains("ne zaman") || text.contains("ucuz") || text.contains("planla")
    }

    public struct Assumptions: Equatable, Sendable {
        public let capacityKWh: Double
        public let chargerKW: Double
        public let targetPercent: Double

        public init(capacityKWh: Double, chargerKW: Double, targetPercent: Double) {
            self.capacityKWh = capacityKWh
            self.chargerKW = chargerKW
            self.targetPercent = targetPercent
        }
    }

    /// Plan sonucunu kullanıcıya gösterilecek metne çevirir. Kullanılan varsayımları söyler.
    public static func answer(plan: ChargePlan?, dayPricePerKWh: Double,
                              hasCheapWindow: Bool, calendar: Calendar,
                              assumptions: Assumptions,
                              departure: Date? = nil) -> String {
        guard let plan else {
            if departure != nil {
                return "Yola çıkış saatine kadar şarj hedefe ulaşamıyor. Hedefi düşürmeyi ya da daha erken bir saati deneyebilirsin."
            }
            return "Bu hedefe belirtilen süre içinde şarjla ulaşılamıyor."
        }
        let hm = DateFormatter()
        hm.locale = Locale(identifier: "tr_TR")
        hm.timeZone = calendar.timeZone
        hm.dateFormat = "HH:mm"
        let start = hm.string(from: plan.startAt)
        let finish = hm.string(from: plan.finishAt)
        let baseline = plan.energyKWh * dayPricePerKWh
        var text = "Şarjı \(start)'de başlatırsan tahmini maliyet \(Int(plan.cost.rounded())) ₺, \(finish)'de biter."
        if hasCheapWindow {
            let saved = Int((baseline - plan.cost).rounded())
            if saved > 0 { text += " Gündüz başlatmaya göre yaklaşık \(saved) ₺ kazanç." }
        } else {
            text += " Gece tarifesi tanımlı değil; gündüz fiyatıyla hesaplandı."
        }
        text += " Varsayımlar: \(ExperienceFormat.oneDecimal(assumptions.chargerKW)) kW şarj, \(ExperienceFormat.oneDecimal(assumptions.capacityKWh)) kWh kapasite, %\(Int(assumptions.targetPercent)) hedef."
        return text
    }
}
