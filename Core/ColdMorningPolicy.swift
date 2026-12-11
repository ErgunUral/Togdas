import Foundation

/// Soğuk sabah ön hazırlık önerisi (özellik #5) — saf karar çekirdeği.
///
/// iOS'ta zamanlanmış bildirim önceden kurulur; çalacağı anda kod çalışmaz.
/// Bu yüzden her taze bulut verisinde (arka plan dahil) **son bilinen** dış
/// sıcaklığa bakılır: eşik altındaysa sıradaki kalkıştan `leadMinutes` önceye
/// bildirim kurulur, değilse kaldırılır. Metin tahmin yapmaz.
///
/// Kurallar: klima **kendiliğinden açılmaz**; bildirim uygulamayı açar,
/// komut onay kapısından geçer. Bilinmeyen/eski sıcaklıkla öneri yok.
enum ColdMorningPolicy {
    static let thresholdC: Double = 3
    static let leadMinutes = 15
    /// Kararda kullanılabilecek en eski dış sıcaklık ölçümü.
    static let maxReadingAge: TimeInterval = 12 * 3_600
    static let notificationIdentifier = "toqdas.coldmorning.v1"
    static let defaultDepartureMinutes = 8 * 60

    static func shouldSchedule(enabled: Bool, outsideC: Double?, readingAge: TimeInterval?) -> Bool {
        guard enabled, let outsideC, outsideC.isFinite,
              let readingAge, readingAge >= 0, readingAge <= maxReadingAge else { return false }
        return outsideC <= thresholdC
    }

    /// Sıradaki bildirim anı: kalkış − `leadMinutes`; bugünkü geçtiyse yarın.
    static func nextFireDate(departureMinutes: Int, now: Date, calendar: Calendar = .current) -> Date? {
        let fireMinutes = ((departureMinutes - leadMinutes) % 1_440 + 1_440) % 1_440
        let start = calendar.startOfDay(for: now)
        guard let today = calendar.date(byAdding: .minute, value: fireMinutes, to: start) else { return nil }
        return today > now ? today : calendar.date(byAdding: .day, value: 1, to: today)
    }

    static func departureText(_ minutes: Int) -> String {
        let m = ((minutes % 1_440) + 1_440) % 1_440
        return String(format: "%02d:%02d", m / 60, m % 60)
    }

    static func content(outsideC: Double, departureMinutes: Int) -> (title: String, body: String) {
        let temp = String(format: "%.0f", outsideC.rounded()).replacingOccurrences(of: "-", with: "−")
        return ("Soğuk sabah: araç ısıtılsın mı?",
                "Son bilinen dış sıcaklık \(temp) °C. Kalkışın \(departureText(departureMinutes)). Klimayı açmak için dokun; komut onayınla gönderilir.")
    }
}
