import Foundation

/// Şarj sırasında enerji/ücret/güç tahmini (widget + canlı etkinlik ortak).
///
/// Araç kWh/kW göndermez; enerji **yüzde farkı × kapasite** ile tahmin
/// edilir ve her metin "≈" taşır. Kayıp payı şebekeden çekilen enerji
/// içindir (AC ~%10, DC ~%5). Fiyat kullanıcı girmediyse ücret "—"
/// (varsayılan fiyatla uydurulmaz). Menzil farkı araç verisidir, "≈" almaz.
struct ChargingCostEstimate: Equatable {
    static let dcThresholdKW = 22.0

    let addedKWh: Double?
    let addedCostTRY: Double?
    let remainingKWh: Double?
    let remainingCostTRY: Double?
    let powerKW: Double?
    let addedRangeKM: Int?

    var isDC: Bool { (powerKW ?? 0) > Self.dcThresholdKW }

    static func lossFactor(powerKW: Double?) -> Double {
        (powerKW ?? 0) > dcThresholdKW ? 1.05 : 1.10
    }

    static func make(startPercent: Double?, currentPercent: Double?, targetPercent: Int?,
                     capacityKWh: Double, pricePerKWh: Double?, dcPricePerKWh: Double? = nil,
                     ratePerMinute: Double?,
                     startRangeKM: Double?, currentRangeKM: Double?) -> ChargingCostEstimate {
        let capacity = (capacityKWh.isFinite && capacityKWh > 0 && capacityKWh <= 200) ? capacityKWh : nil
        func valid(_ p: Double?) -> Double? { p.flatMap { $0.isFinite && (0...100).contains($0) ? $0 : nil } }
        let start = valid(startPercent), now = valid(currentPercent)

        let power: Double? = {
            guard let capacity, let rate = ratePerMinute, rate.isFinite, rate > 0.02 else { return nil }
            return rate / 100 * capacity * 60
        }()
        let loss = lossFactor(powerKW: power)
        let price = Self.price(powerKW: power, ac: pricePerKWh, dc: dcPricePerKWh)
        let added: Double? = {
            guard let capacity, let start, let now, now >= start else { return nil }
            return (now - start) / 100 * capacity
        }()
        let remaining: Double? = {
            guard let capacity, let now, let target = targetPercent, Double(target) > now else { return nil }
            return (Double(target) - now) / 100 * capacity
        }()
        let range: Int? = {
            guard let a = startRangeKM, let b = currentRangeKM, a.isFinite, b.isFinite, b >= a else { return nil }
            return Int((b - a).rounded())
        }()
        return ChargingCostEstimate(
            addedKWh: added,
            addedCostTRY: zip2(added, price).map { $0 * $1 * loss },
            remainingKWh: remaining,
            remainingCostTRY: zip2(remaining, price).map { $0 * $1 * loss },
            powerKW: power,
            addedRangeKM: range)
    }

    /// Güç DC ise (ve DC fiyatı girildiyse) DC fiyatı, değilse AC fiyatı.
    static func price(powerKW: Double?, ac: Double?, dc: Double?) -> Double? {
        let ok: (Double?) -> Double? = { $0.flatMap { $0.isFinite && $0 > 0 && $0 <= 100 ? $0 : nil } }
        if (powerKW ?? 0) > dcThresholdKW, let dc = ok(dc) { return dc }
        return ok(ac)
    }

    private static func zip2(_ a: Double?, _ b: Double?) -> (Double, Double)? {
        guard let a, let b else { return nil }
        return (a, b)
    }

    // MARK: Metinler

    static func kwh(_ v: Double) -> String {
        String(format: "%.1f", v).replacingOccurrences(of: ".", with: ",") + " kWh"
    }
    static func tl(_ v: Double) -> String {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "tr_TR"); f.numberStyle = .decimal; f.maximumFractionDigits = 0
        return (f.string(from: NSNumber(value: v.rounded())) ?? "\(Int(v.rounded()))") + " ₺"
    }

    /// "≈ 12,4 kWh · ≈ 136 ₺ · +85 km"
    var addedText: String {
        var parts: [String] = []
        parts.append(addedKWh.map { "≈ \(Self.kwh($0))" } ?? "— kWh")
        parts.append(addedCostTRY.map { "≈ \(Self.tl($0))" } ?? "— ₺")
        if let addedRangeKM { parts.append("+\(addedRangeKM) km") }
        return parts.joined(separator: " · ")
    }

    /// "%80'e ≈ 21,2 kWh · ≈ 233 ₺"; hedef yok/ulaşıldıysa nil.
    func remainingText(target: Int?) -> String? {
        guard let target, let remainingKWh else { return nil }
        var text = "%\(target)'e ≈ \(Self.kwh(remainingKWh))"
        if let remainingCostTRY { text += " · ≈ \(Self.tl(remainingCostTRY))" }
        return text
    }

    /// "≈ 11 kW (AC)"; hız ölçülemediyse nil.
    var powerText: String? {
        powerKW.map { "≈ \(Int($0.rounded())) kW (\(isDC ? "DC" : "AC"))" }
    }

    /// Ay içindeki tamamlanmış oturumlardan tahmini harcama (sunucu toplamı
    /// yoksa yedek). Fiyat yoksa nil.
    static func monthEstimate(history: [(start: Double?, end: Double?, endedAt: Date, rate: Double?)],
                              capacityKWh: Double, pricePerKWh: Double?, dcPricePerKWh: Double? = nil,
                              now: Date = Date(),
                              calendar: Calendar = .current) -> (costTRY: Double, sessions: Int)? {
        guard pricePerKWh != nil || dcPricePerKWh != nil, capacityKWh > 0 else { return nil }
        var total = 0.0, count = 0
        for h in history where calendar.isDate(h.endedAt, equalTo: now, toGranularity: .month) {
            guard let s = h.start, let e = h.end, e > s else { continue }
            let power = h.rate.map { $0 / 100 * capacityKWh * 60 }
            guard let price = price(powerKW: power, ac: pricePerKWh, dc: dcPricePerKWh) else { continue }
            total += (e - s) / 100 * capacityKWh * price * lossFactor(powerKW: power)
            count += 1
        }
        return count > 0 ? (total, count) : nil
    }
}

/// Hazır operatör tarifeleri (kullanıcı tek dokunuşla uygular; sonra
/// elle değiştirebilir). Fiyatlar değişir: tarih metinde gösterilir.
struct ChargingTariff: Equatable {
    let name: String
    let acPerKWh: Double
    let dcPerKWh: Double
    let asOf: String

    /// Astor Şarj — kamuya açık tarife listeleri (Eyl–Eki 2026).
    static let astor = ChargingTariff(name: "Astor Şarj", acPerKWh: 9.89, dcPerKWh: 13.99, asOf: "Ekim 2026")

    var summary: String {
        func f(_ v: Double) -> String { String(format: "%.2f", v).replacingOccurrences(of: ".", with: ",") }
        return "\(name): AC \(f(acPerKWh)) ₺ · DC \(f(dcPerKWh)) ₺ (\(asOf))"
    }
}
