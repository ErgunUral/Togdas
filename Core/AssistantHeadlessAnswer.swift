// Uygulama açık değilken (Siri / Kısayollar) cevap üretir. Yalnızca son kaydedilmiş
// araç verisini kullanır; canlı bağlantı yoksa bunu ve verinin yaşını açıkça söyler.
// Komut göndermez: komut isteklerinde uygulamayı açıp onaylamayı önerir.

import Foundation

struct HeadlessVehicleData: Equatable {
    var batteryPercent: Double?
    var rangeKM: Double?
    var locked: Bool?
    var auxiliaryBatteryPercent: Double?
    var savedAt: Date
}

enum AssistantHeadlessAnswer {
    static func text(for question: String, data: HeadlessVehicleData?, now: Date) -> String {
        switch AssistantRouter().route(question) {
        case .query(.status(let topic)):
            guard let data else { return "Araç verisi yok. Toqdas'ı açıp bir kez yenileyin." }
            return statusText(topic, data: data, now: now)
        case .query(.help):
            return VoiceCommandPolicy.helpText
        case .query:
            return "Bu bilgi için Toqdas'ı açman gerekiyor."
        case .action:
            return "Komutlar Siri'den çalıştırılmaz. Toqdas'ı açıp onaylayarak gönderebilirsin."
        case .clarify(reason: .multipleActions):
            return "Tek seferde bir işlem sorabilirim. Hangisini istersin?"
        case .clarify(reason: .unknown):
            return "Bunu anlayamadım. Örnek: arabanın şarjı kaç."
        }
    }

    private static func statusText(_ topic: VoiceStatusTopic, data: HeadlessVehicleData, now: Date) -> String {
        let age = ageText(now.timeIntervalSince(data.savedAt))
        switch topic {
        case .battery:
            guard let percent = data.batteryPercent else { return "Batarya bilgisi yok. \(age)" }
            return "Batarya yüzde \(Int(percent.rounded())). \(age)"
        case .range:
            guard let range = data.rangeKM else { return "Menzil bilgisi yok. \(age)" }
            return "Menzil \(Int(range.rounded())) kilometre. \(age)"
        case .locks:
            guard let locked = data.locked else { return "Kilit durumu bilinmiyor. \(age)" }
            return "\(locked ? "Kapılar kilitli." : "Kapılar açık."), \(age)"
        case .auxiliaryBattery:
            guard let percent = data.auxiliaryBatteryPercent else { return "12 V akü bilgisi yok. \(age)" }
            return "12 V akü yüzde \(Int(percent.rounded())). \(age)"
        default:
            return "Bu bilgi için Toqdas'ı açman gerekiyor."
        }
    }

    static func ageText(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds))
        if s < 120 { return "Az önce kaydedildi." }
        if s < 3_600 { return "\(s / 60) dakika önce kaydedildi; güncel olmayabilir." }
        return "\(s / 3_600) saat önce kaydedildi; güncel olmayabilir."
    }
}
