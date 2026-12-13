import Foundation

/// 12 V akü günlük geçmişi (Android `aux_history_<vin>_<tarih>` paritesi).
///
/// Gün başına **en güncel** ölçüm saklanır; daha eski zamanlı aynı gün
/// kaydı yok sayılır. Eksik gün gösterimde `—` olur ("bilgi yok" ≠ uyarı,
/// ≠ 0); gerçek 0 değeri `%0` olarak korunur.
///
/// Kasıtlı sınırlar:
/// - Yüzde aralığı dışı (0–100) ve sonlu olmayan değerler kaydedilmez.
/// - En fazla `maxSamples` gün tutulur; eskiden silinir.
/// - Mesafe/trend iddiası taşımaz: bu ham günlük değerlerdir.
struct AuxiliaryBatteryHistory: Codable, Equatable {
    struct Sample: Codable, Equatable {
        let day: String
        let percent: Int
        let recordedAt: Date
    }

    private(set) var samples: [Sample] = []

    /// En son ölçüm (değer + ölçüm zamanı). Canlı ve bulut okumaları aynı geçmişe
    /// yazıldığından, ekranın değeri ve zamanı bu tek kayıttan gelir.
    var latest: Sample? { samples.max { $0.recordedAt < $1.recordedAt } }

    /// Android tarafı da günlük kaba tutar; 30 gün makul bir üst sınırdır.
    static let maxSamples = 30

    /// Kayıt: aynı günün daha yeni ölçümü eskisini değiştirir; daha eski
    /// zamanlı kayıt mevcutsa `false` döner (geriye yazım engellenir).
    mutating func record(percent: Double?, on date: Date, calendar: Calendar = .current) -> Bool {
        guard let percent, percent.isFinite, percent >= 0, percent <= 100 else { return false }
        let day = Self.dayKey(for: date, calendar: calendar)
        let sample = Sample(day: day, percent: Int(percent.rounded()), recordedAt: date)
        if let index = samples.firstIndex(where: { $0.day == day }) {
            guard samples[index].recordedAt <= sample.recordedAt else { return false }
            samples[index] = sample
        } else {
            samples.append(sample)
        }
        samples.sort { $0.day < $1.day }
        if samples.count > Self.maxSamples {
            samples.removeFirst(samples.count - Self.maxSamples)
        }
        return true
    }

    /// Son `count` günün gösterim değerleri **eskiden yeniye** (bugün dahil).
    /// Kaydı olmayan gün `—` döner.
    func displayValues(count: Int, today: Date, calendar: Calendar = .current) -> [String] {
        let days = (0..<max(1, count)).compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
        let keys = days.map { Self.dayKey(for: $0, calendar: calendar) }
        return Array(
            keys
                .map { key -> String in
                    guard let sample = samples.last(where: { $0.day == key }) else { return "—" }
                    return "%\(sample.percent)"
                }
                .reversed()
        )
    }

    /// Son `count` günün sayısal değerleri eskiden yeniye (bugün dahil);
    /// kaydı olmayan gün `nil` döner (gösterimde "—", asla 0 değil).
    /// Gerçek 0 değeri `0.0` olarak korunur.
    func numericValues(count: Int, today: Date, calendar: Calendar = .current) -> [Double?] {
        let days = (0..<max(1, count)).compactMap { calendar.date(byAdding: .day, value: -$0, to: today) }
        let keys = days.map { Self.dayKey(for: $0, calendar: calendar) }
        return Array(
            keys
                .map { key -> Double? in
                    guard let sample = samples.last(where: { $0.day == key }) else { return nil }
                    return Double(sample.percent)
                }
                .reversed()
        )
    }

    /// "2026-11-11" biçimli gün anahtarı; yerel takvim günü esas alınır.
    static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        return String(
            format: "%04d-%02d-%02d",
            components.year ?? 0,
            components.month ?? 0,
            components.day ?? 0
        )
    }
}

/// 12 V akü trendi: günlük geçmişten yön ve net değişim çıkarımı.
/// Kasıtlı sınırlar:
/// - Kaydı olmayan günler `nil` kalır ("bilgi yok" ≠ 0); yön çıkarımı
///   yalnız **bilinen** günler arasında yapılır.
/// - Tek bilinen gün veya hiç bilinen gün yoksa trend üretilmez (nil) —
///   tek örnekten "düşüyor" iddiası dürüst değildir.
/// - Bant genişliği ±3 puan: gürültü (şarj sonrası küçük sıçramalar)
///   yön üretmez; bandın altındaki değişim "kararlı" sayılır.
struct AuxiliaryBatteryTrend: Equatable {
    enum Direction: Equatable {
        case declining, stable, rising

        var text: String {
            switch self {
            case .declining: return "düşüş eğilimi"
            case .stable: return "kararlı"
            case .rising: return "toparlanıyor"
            }
        }
    }

    /// Son `days` günün değerleri eskiden yeniye (bugün dahil); eksik gün nil.
    let dailyValues: [Double?]
    /// Bilinen ilk → bilinen son günün yönü; yeterli veri yoksa nil.
    let direction: Direction?
    /// Bilinen ilk ve son değer arasındaki net fark (puan); veri yoksa nil.
    let change: Double?
    /// Bilinen günler içinde en düşük/en yüksek yüzde; veri yoksa nil.
    let minPercent: Int?
    let maxPercent: Int?

    static func make(history: AuxiliaryBatteryHistory, days: Int = 7,
                     today: Date = Date(), calendar: Calendar = .current,
                     changeBand: Double = 3) -> AuxiliaryBatteryTrend {
        let values = history.numericValues(count: days, today: today, calendar: calendar)
        let known = values.compactMap { $0 }
        guard known.count >= 2, let first = known.first, let last = known.last else {
            return AuxiliaryBatteryTrend(dailyValues: values, direction: nil,
                                         change: nil, minPercent: nil, maxPercent: nil)
        }
        let change = last - first
        let direction: Direction = change <= -changeBand ? .declining
            : change >= changeBand ? .rising : .stable
        return AuxiliaryBatteryTrend(
            dailyValues: values,
            direction: direction,
            change: change,
            minPercent: Int(known.min()!.rounded()),
            maxPercent: Int(known.max()!.rounded()))
    }

    // MARK: Erken uyarı (özellik #3)

    static let forecastMinimumDays = 4
    /// Bundan yavaş düşüş tahmin üretmez (günlük gürültü).
    static let forecastMinimumSlope = -0.5
    static let forecastHorizonDays = 14
    static let forecastNotifyDays = 7

    /// Bilinen günlere en küçük kareler doğrusu: puan/gün. Veri azsa nil.
    var dailySlope: Double? {
        let points = dailyValues.enumerated().compactMap { i, v in v.map { (Double(i), $0) } }
        guard points.count >= Self.forecastMinimumDays else { return nil }
        let n = Double(points.count)
        let mx = points.map(\.0).reduce(0, +) / n
        let my = points.map(\.1).reduce(0, +) / n
        let sxx = points.reduce(0) { $0 + ($1.0 - mx) * ($1.0 - mx) }
        guard sxx > 0 else { return nil }
        let sxy = points.reduce(0) { $0 + ($1.0 - mx) * ($1.1 - my) }
        return sxy / sxx
    }

    /// Bu hızla kritik eşiğe (`AuxiliaryBatteryPolicy.criticalPercent`) kaç
    /// gün kaldığı. Düşüş yoksa, zaten kritikse ya da ufuk dışındaysa nil.
    var daysToCritical: Int? {
        guard let slope = dailySlope, slope <= Self.forecastMinimumSlope,
              let last = dailyValues.compactMap({ $0 }).last else { return nil }
        let critical = Double(AuxiliaryBatteryPolicy.criticalPercent)
        guard last > critical else { return nil }
        let days = Int(((last - critical) / -slope).rounded(.up))
        return days <= Self.forecastHorizonDays ? days : nil
    }

    /// "Bu hızla ~5 günde kritik (%25)"; tahmin yoksa nil. Tahmin olduğu
    /// açıkça yazılır.
    func forecastText() -> String? {
        guard let days = daysToCritical else { return nil }
        return "Bu hızla ~\(days) günde kritik (%\(AuxiliaryBatteryPolicy.criticalPercent)) · tahmin"
    }

    /// Erken uyarı bildirimi gerekir mi? Uyarı bandına (%40) düşmeden,
    /// ≤7 gün kaldığında; bandın içindeyse mevcut 12 V uyarısı devralır.
    var shouldNotifyForecast: Bool {
        guard let days = daysToCritical, days <= Self.forecastNotifyDays,
              let last = dailyValues.compactMap({ $0 }).last else { return false }
        return last > Double(AuxiliaryBatteryPolicy.warningPercent)
    }

    /// Ekranda tek satırlık özet; veri yoksa nil ("—" kalabalığı yerine).
    func summaryText() -> String? {
        guard let direction, let change else { return nil }
        let sign = change >= 0 ? "+" : "−"
        let magnitude = Int(abs(change).rounded())
        var text = "\(sign)\(magnitude) puan, \(direction.text)"
        if let minPercent, let maxPercent {
            text += " · en düşük %\(minPercent) / en yüksek %\(maxPercent)"
        }
        return text
    }
}
