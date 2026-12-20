import Foundation

/// 12 V aküde **kısa sürede hızlı düşüş** tespiti.
///
/// Neden: mutlak eşik (%40) ile uyarı, akü zaten zayıfken gelir. Gerçek
/// vakada (2026-12-19 → 12-20) akü 24 saatten kısa sürede %74'ten %42'ye
/// düştü; %40'a inmeden önce uyarı verecek bir kural yoktu.
///
/// Kural: son iki ölçüm arasında `windowHours` içinde en az `minDrop` puan
/// düşüş varsa "hızlı düşüş". Ölçümler arasında süre `windowHours`'u
/// aşıyorsa karar üretilmez (eski veriden "hızlı" iddiası yapılmaz).
///
/// Kasıtlı sınırlar:
/// - Yalnız iki ölçüm gerekir; tek ölçümden trend çıkarılmaz.
/// - Artışlar (şarj sonrası) asla uyarı üretmez.
/// - Bu bir teşhis değil, uyarıdır: sebep (ör. araç uyanıklığı) ayrıca araştırılır.
struct AuxiliaryBatteryRapidDrop: Equatable {
    let fromPercent: Int
    let toPercent: Int
    let hours: Double

    var drop: Int { fromPercent - toPercent }

    static let minDrop = 10
    static let windowHours: Double = 24

    /// Geçmişteki son iki ölçüme bakar. Koşul sağlanmazsa `nil`.
    static func detect(in history: AuxiliaryBatteryHistory) -> AuxiliaryBatteryRapidDrop? {
        let ordered = history.samples.sorted { $0.recordedAt < $1.recordedAt }
        guard ordered.count >= 2 else { return nil }
        let previous = ordered[ordered.count - 2]
        let latest = ordered[ordered.count - 1]
        let hours = latest.recordedAt.timeIntervalSince(previous.recordedAt) / 3600
        guard hours > 0, hours <= windowHours else { return nil }
        let drop = previous.percent - latest.percent
        guard drop >= minDrop else { return nil }
        return AuxiliaryBatteryRapidDrop(fromPercent: previous.percent,
                                         toPercent: latest.percent,
                                         hours: hours)
    }
}
