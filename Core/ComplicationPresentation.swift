import Foundation

/// Saat komplikasyonlarının gösterim kararı — SwiftUI'siz, saf ve testli.
///
/// Widget görünümleri yalnız bu yapıyı okur; metin/ton/halka kararı tek
/// yerde verilir. Kurallar:
/// - Eksik değer "—"dir, halka boş çizilir; gerçek %0 korunur.
/// - 1 saatten eski veri (`WatchSnapshot.staleAfter`) "Eski veri" olarak
///   işaretlenir ama son bilinen kilit durumu gizlenmez ("son bilinen").
/// - VIN hiçbir metne girmez; komplikasyon salt okunurdur.
struct ComplicationPresentation: Equatable {
    enum Metric: Equatable { case battery, auxiliary, range }

    struct Ring: Equatable {
        /// 0…1 doluluk; değer yoksa nil (halka boş çizilir, %0 değil).
        let fraction: Double?
        let valueText: String
        let label: String
        let tone: VisualTone
    }

    let hasData: Bool
    let isStale: Bool
    let isCharging: Bool
    /// "Kilitli" / "Açık" / "Bilinmiyor" / "—" (hiç veri yok).
    let lockText: String
    let lockTone: VisualTone
    /// Eski veride bilinen kilit durumu: soluk + "son bilinen" gösterilir.
    let isLastKnown: Bool
    /// Kısa durum satırı: "Eski veri · 1 sa", "Bilgi yok", "Şarjda %64 → %80"
    /// ya da güncel veride boş (görünüm göreli süreyi kendisi çizer).
    let statusText: String
    /// "%78 · 365 km" — eksik parçalar "—".
    let summaryText: String
    let inlineText: String
    let updatedAt: Date?
    /// Verinin eskiyeceği an; zaman çizelgesi bu anda yeni kayıt üretir.
    let staleAt: Date?

    private let battery: Double?
    private let auxiliary: Double?
    private let rangeKM: Double?

    static let empty = make(snapshot: nil, now: Date(timeIntervalSince1970: 0))

    static func make(snapshot: WatchSnapshot?, now: Date) -> ComplicationPresentation {
        guard let snapshot else {
            return ComplicationPresentation(
                hasData: false, isStale: false, isCharging: false,
                lockText: "—", lockTone: .neutral, isLastKnown: false,
                statusText: "Bilgi yok", summaryText: "— · —",
                inlineText: "Toqdas · bilgi yok",
                updatedAt: nil, staleAt: nil,
                battery: nil, auxiliary: nil, rangeKM: nil)
        }
        let updated = Date(timeIntervalSince1970: snapshot.updatedAt)
        let stale = WatchSnapshot.isStale(updatedAt: snapshot.updatedAt, now: now)
        let charging = isCharging(active: snapshot.chargingActive, state: snapshot.chargingState)
        let battery = valid(snapshot.batteryPercent)
        let lockText: String
        switch snapshot.locked {
        case true: lockText = "Kilitli"
        case false: lockText = "Açık"
        case nil: lockText = "Bilinmiyor"
        }
        let name = snapshot.vehicleName.isEmpty ? "Toqdas" : snapshot.vehicleName

        let status: String
        let inline: String
        if stale {
            status = "Eski veri · \(ageText(from: updated, now: now))"
            inline = "\(name) · Eski veri · \(ageText(from: updated, now: now))"
        } else if charging {
            status = chargeText(battery: battery, target: snapshot.chargingTargetPercent)
            inline = "\(name) · \(status)"
        } else {
            status = ""
            inline = "\(name) · \(lockText) · \(percentText(battery))"
        }

        return ComplicationPresentation(
            hasData: true, isStale: stale, isCharging: charging,
            lockText: lockText,
            lockTone: LockVisual.tone(locked: snapshot.locked, isStale: stale),
            isLastKnown: stale && snapshot.locked != nil,
            statusText: status,
            summaryText: "\(percentText(battery)) · \(rangeText(snapshot.rangeKM))",
            inlineText: inline,
            updatedAt: updated,
            staleAt: updated.addingTimeInterval(WatchSnapshot.staleAfter),
            battery: battery,
            auxiliary: valid(snapshot.auxiliaryBatteryPercent),
            rangeKM: snapshot.rangeKM.flatMap { $0.isFinite && $0 >= 0 ? $0 : nil })
    }

    func ring(_ metric: Metric) -> Ring {
        switch metric {
        case .battery:
            let tone: VisualTone
            if isStale || battery == nil { tone = isStale ? .warning : .neutral }
            else if let b = battery, b <= 20 { tone = .negative }
            else { tone = .positive }
            return Ring(fraction: battery.map { $0 / 100 }, valueText: Self.percentText(battery),
                        label: isCharging ? "Şarj" : "Batarya", tone: tone)
        case .auxiliary:
            let tone: VisualTone
            if isStale { tone = .warning }
            else if auxiliary == nil { tone = .neutral }
            else if let a = AuxiliaryBatteryPolicy.assess(auxiliary) { tone = a.isCritical ? .negative : .warning }
            else { tone = .positive }
            return Ring(fraction: auxiliary.map { $0 / 100 }, valueText: Self.percentText(auxiliary),
                        label: "12 V", tone: tone)
        case .range:
            // Menzil için doluluk batarya oranından; değer metni km.
            return Ring(fraction: battery.map { $0 / 100 },
                        valueText: rangeKM.map { "\(Int($0.rounded()))" } ?? "—",
                        label: "km", tone: isStale ? .warning : (rangeKM == nil ? .neutral : .positive))
        }
    }

    // MARK: - Yardımcılar

    static func isCharging(active: Bool?, state: String?) -> Bool {
        if active == true { return true }
        guard let raw = state?.lowercased() else { return false }
        if raw.contains("not") || raw.contains("finish") || raw.contains("complete") || raw.contains("schedule") {
            return false
        }
        return raw.contains("charg")
    }

    /// Kısa yaş: "az önce", "12 dk", "3 sa", "2 gün". Gelecek zamanlı
    /// (saat kayması) veri "az önce" sayılır.
    static func ageText(from date: Date, now: Date) -> String {
        let seconds = max(0, now.timeIntervalSince(date))
        if seconds < 60 { return "az önce" }
        if seconds < 3_600 { return "\(Int(seconds / 60)) dk" }
        if seconds < 86_400 { return "\(Int(seconds / 3_600)) sa" }
        return "\(Int(seconds / 86_400)) gün"
    }

    static func percentText(_ value: Double?) -> String {
        guard let value = valid(value) else { return "—" }
        return "%\(Int(value.rounded()))"
    }

    private static func rangeText(_ km: Double?) -> String {
        guard let km, km.isFinite, km >= 0 else { return "—" }
        return "\(Int(km.rounded())) km"
    }

    private static func chargeText(battery: Double?, target: Int?) -> String {
        guard let battery else { return "Şarjda" }
        let pct = "%\(Int(battery.rounded()))"
        guard let target else { return "Şarjda \(pct)" }
        return "Şarjda \(pct) → %\(target)"
    }

    private static func valid(_ value: Double?) -> Double? {
        guard let value, value.isFinite, value >= 0, value <= 100 else { return nil }
        return value
    }
}
