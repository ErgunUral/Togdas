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

    /// Plan sonucunu kullanıcıya gösterilecek metne çevirir. Varsayımları açıkça söyler.
    public static func answer(plan: ChargePlan?, dayPricePerKWh: Double,
                              hasCheapWindow: Bool, calendar: Calendar) -> String {
        guard let plan else {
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
        text += " Varsayımlar: 11 kW şarj, 88,5 kWh kapasite, %80 hedef."
        return text
    }
}
