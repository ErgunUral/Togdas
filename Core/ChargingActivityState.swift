import Foundation

/// Şarj canlı etkinliği (Live Activity, özellik #10) içeriği — saf ve
/// testli. ActivityKit tanımı `Shared/ChargingActivityAttributes.swift`'te.
///
/// Sınır: APNs push sunucusu yok; kart yalnız uygulama uyandığında (bulut/
/// BLE verisi) güncellenir. Bu yüzden `staleAfter` sonra iOS kartı eski
/// gösterir ve kartta son güncelleme saati yazar. Değer yoksa kart açılmaz.
struct ChargingActivityState: Codable, Hashable, Sendable {
    var percent: Int
    var target: Int?
    /// Tahmini hedefe varış (yalnız ölçülmüş hızla); yoksa nil ("—").
    var finishAt: Date?
    var updatedAt: Date
    /// Hazır metinler (ChargingCostEstimate): "≈ 12,4 kWh · ≈ 136 ₺ · +65 km",
    /// "%80'e ≈ 23,0 kWh · ≈ 253 ₺", "≈ 11 kW (AC)". Yoksa satır gizlenir.
    var added: String?
    var remaining: String?
    var power: String?

    static let staleAfter: TimeInterval = 900
    /// Bundan yavaş hız tahmin üretmez (ChargingSessionTracker ile aynı).
    static let minimumRate = 0.02

    static func make(percent: Double?, target: Int?, ratePerMinute: Double?,
                     updatedAt: Date) -> ChargingActivityState? {
        guard let percent, percent.isFinite, (0...100).contains(percent) else { return nil }
        var finish: Date?
        if let target, Double(target) > percent,
           let rate = ratePerMinute, rate.isFinite, rate > minimumRate {
            finish = updatedAt.addingTimeInterval((Double(target) - percent) / rate * 60)
        }
        return ChargingActivityState(percent: Int(percent.rounded()), target: target,
                                     finishAt: finish, updatedAt: updatedAt)
    }

    /// Çubuk doluluğu: hedef varsa hedefe göre, yoksa %100'e göre.
    var fraction: Double {
        let goal = Double(target ?? 100)
        return goal > 0 ? min(1, Double(percent) / goal) : 0
    }

    var reachedTarget: Bool { target.map { percent >= $0 } ?? false }

    func staleDate() -> Date { updatedAt.addingTimeInterval(Self.staleAfter) }

    static func clock(_ date: Date, timeZone: TimeZone = .current) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let c = cal.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }

    /// "~22:40'ta %80" / "Hedefe ulaşıldı" / "Bitiş tahmini yok".
    func finishText(timeZone: TimeZone = .current) -> String {
        if reachedTarget { return "Hedefe ulaşıldı" }
        guard let finishAt, let target else { return "Bitiş tahmini yok" }
        return "~\(Self.clock(finishAt, timeZone: timeZone))'ta %\(target)"
    }
}

/// Canlı etkinliğin yaşam döngüsü kararı.
enum ChargingActivityAction: Equatable {
    case start, update, end, none

    static func decide(charging: Bool, hasState: Bool, hasActivity: Bool) -> ChargingActivityAction {
        switch (charging && hasState, hasActivity) {
        case (true, false): return .start
        case (true, true): return .update
        case (false, true): return .end
        case (false, false): return .none
        }
    }
}
