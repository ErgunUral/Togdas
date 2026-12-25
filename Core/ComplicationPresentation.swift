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

    /// Şarj kararı için en fazla yaş. `ChargingActivityState.staleAfter` ile
    /// aynı; saat hedefi Core'un tamamını almadığı için burada sabit tutulur.
    static let chargingFreshness: TimeInterval = 900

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
        // Şarj kararı yalnızca taze veriye dayanır: "şarj" telemetrisi son
        // görüntüde kalıp "bitti" gelmezse widget sonsuza kadar şarj gösterirdi.
        let charging = !(now.timeIntervalSince(updated) > chargingFreshness)
            && isCharging(active: snapshot.chargingActive, state: snapshot.chargingState)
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

// MARK: - Sesli/yazılı durum özeti (özellik #8, Eylem Düğmesi)

extension ComplicationPresentation {
    /// Eylem Düğmesi / Kısayol için tek cümlelik durum. Komut göndermez.
    /// Eksik değer söylenmez ("0" uydurulmaz); eski veride "son bilinen" der.
    static func spokenStatus(snapshot: WatchSnapshot?, now: Date) -> String {
        guard let s = snapshot else {
            return "Toqdas: henüz araç verisi yok. iPhone'da Toqdas'ı açın."
        }
        let p = make(snapshot: s, now: now)
        let name = s.vehicleName.isEmpty ? "Araç" : s.vehicleName
        var parts: [String] = []
        switch s.locked {
        case true: parts.append(p.isStale ? "\(name) son bilinen durumda kilitli" : "\(name) kilitli")
        case false: parts.append(p.isStale ? "\(name) son bilinen durumda kilitsiz" : "\(name) kilitsiz")
        case nil: parts.append("\(name) kilit durumu bilinmiyor")
        }
        if s.doorCount > 0, s.openDoors > 0 { parts.append("\(s.openDoors) kapı açık") }
        if s.trunkAjar == true { parts.append("bagaj açık") }
        var values: [String] = []
        if let b = s.batteryPercent, b.isFinite { values.append("batarya yüzde \(Int(b.rounded()))") }
        if let r = s.rangeKM, r.isFinite { values.append("menzil \(Int(r.rounded())) kilometre") }
        if let a = s.auxiliaryBatteryPercent, a.isFinite { values.append("12 volt yüzde \(Int(a.rounded()))") }
        var text = parts.joined(separator: ", ") + "."
        if !values.isEmpty { text += " " + values.joined(separator: ", ").capitalizedSentence + "." }
        let age = ageText(from: Date(timeIntervalSince1970: s.updatedAt), now: now)
        text += age == "az önce" ? " Veri az önce alındı." : " Veri \(age) önce alındı."
        return text
    }
}

private extension String {
    var capitalizedSentence: String {
        guard let first else { return self }
        return first.uppercased() + dropFirst()
    }
}

// MARK: - Akıllı Yığın önemi (özellik #7)

/// watchOS Akıllı Yığın (Smart Stack) widget'ı hangi anda öne getireceğine
/// zaman çizelgesi kaydının önem puanıyla karar verir. Puan yalnız taze
/// veride verilir; eski/bilinmeyen veride 0 (yığını meşgul etmez).
enum ComplicationRelevance {
    struct Value: Equatable {
        let score: Float
        let duration: TimeInterval
    }

    static func value(snapshot: WatchSnapshot?, now: Date) -> Value {
        guard let s = snapshot, !WatchSnapshot.isStale(updatedAt: s.updatedAt, now: now) else {
            return Value(score: 0, duration: 0)
        }
        if (s.doorCount > 0 && s.openDoors > 0) || s.trunkAjar == true {
            return Value(score: 100, duration: 1_800)
        }
        if ComplicationPresentation.isCharging(active: s.chargingActive, state: s.chargingState) {
            return Value(score: 80, duration: 3_600)
        }
        if AuxiliaryBatteryPolicy.assess(s.auxiliaryBatteryPercent)?.isCritical == true {
            return Value(score: 60, duration: 3_600)
        }
        if s.ready {
            return Value(score: 50, duration: 600)
        }
        return Value(score: 0, duration: 0)
    }
}

// MARK: - Seçilebilir göstergeler (W5.1)

/// "Toqdas Bilgi" komplikasyonunda kullanıcının seçtiği gösterge.
/// `rawValue` App Intent parametresinde saklanır: **değiştirilmez**.
enum ComplicationGauge: String, CaseIterable, Sendable {
    case battery, auxiliary, range, charging, chargeFinish
    case doors, insideTemperature, outsideTemperature, climate
    case tire, maintenance, odometer
    case lastCommand, link, proximity, lastSeen, sessionQuality

    /// Halka/köşe altındaki kısa başlık.
    var title: String {
        switch self {
        case .battery: return "Batarya"
        case .auxiliary: return "12 V"
        case .range: return "km"
        case .charging: return "Şarj"
        case .chargeFinish: return "Bitiş"
        case .doors: return "Kapı"
        case .insideTemperature: return "İç"
        case .outsideTemperature: return "Dış"
        case .climate: return "Klima"
        case .tire: return "Lastik"
        case .maintenance: return "Bakım"
        case .odometer: return "Km"
        case .lastCommand: return "Komut"
        case .link: return "Bağlantı"
        case .proximity: return "Yakınlık"
        case .lastSeen: return "Görülme"
        case .sessionQuality: return "Oturum"
        }
    }

    /// Kadran düzenleyicisindeki seçenek adı.
    var menuTitle: String {
        switch self {
        case .battery: return "Batarya"
        case .auxiliary: return "12 V akü"
        case .range: return "Menzil"
        case .charging: return "Şarj durumu"
        case .chargeFinish: return "Şarj bitiş tahmini"
        case .doors: return "Kapılar ve bagaj"
        case .insideTemperature: return "İç sıcaklık"
        case .outsideTemperature: return "Dış sıcaklık"
        case .climate: return "Klima"
        case .tire: return "En düşük lastik"
        case .maintenance: return "Sonraki bakım"
        case .odometer: return "Kilometre"
        case .lastCommand: return "Son komut"
        case .link: return "Bağlantı"
        case .proximity: return "Yakınlık otomasyonu"
        case .lastSeen: return "Son görülme"
        case .sessionQuality: return "Bağlantı kalitesi"
        }
    }
}

/// Tek göstergenin çizim kararı. `fraction` nil ise halka çizilmez,
/// `symbol` gösterilir; asla %0 sahtesi yapılmaz.
struct ComplicationTile: Equatable {
    let title: String
    /// Dar alan değeri: "%75", "14°", "Kapalı", "2 açık", "—".
    let valueText: String
    /// Geniş alan (dikdörtgen/satır içi) metni.
    let detailText: String
    let fraction: Double?
    let tone: VisualTone
    /// Halka yokken gösterilecek SF Symbol adı.
    let symbol: String
}

extension ComplicationPresentation {
    /// Klima durumu bu süreden eskiyse "eski" sayılır (doğrulanmış okuma).
    static let climateFreshness: TimeInterval = 1_800
    /// Bakım: bu kadar km kala uyarı tonu (uygulamadaki kartla aynı).
    static let maintenanceWarningKM: Double = 500

    static func tile(_ gauge: ComplicationGauge, snapshot: WatchSnapshot?, now: Date,
                     timeZone: TimeZone = .current) -> ComplicationTile {
        let title = gauge.title
        guard let s = snapshot else {
            return ComplicationTile(title: title, valueText: "—", detailText: "\(gauge.menuTitle): bilgi yok",
                                    fraction: nil, tone: .neutral, symbol: symbol(gauge))
        }
        let p = make(snapshot: s, now: now)
        var t = rawTile(gauge, s: s, p: p, now: now, timeZone: timeZone)
        // Eski veride değer gizlenmez ama ton uyarıya döner ve metin eskiyi söyler.
        if p.isStale, gauge != .link {
            t = ComplicationTile(title: t.title, valueText: t.valueText,
                                 detailText: "\(t.detailText) · eski (\(ageText(from: Date(timeIntervalSince1970: s.updatedAt), now: now)))",
                                 fraction: t.fraction, tone: t.valueText == "—" ? .neutral : .warning,
                                 symbol: t.symbol)
        }
        return t
    }

    private static func symbol(_ gauge: ComplicationGauge) -> String {
        switch gauge {
        case .battery: return "battery.75percent"
        case .auxiliary: return "minus.plus.batteryblock"
        case .range: return "road.lanes"
        case .charging: return "bolt.fill"
        case .chargeFinish: return "clock"
        case .doors: return "car.side"
        case .insideTemperature, .outsideTemperature: return "thermometer.medium"
        case .climate: return "fan"
        case .tire: return "tirepressure"
        case .maintenance: return "wrench.and.screwdriver"
        case .odometer: return "gauge.with.dots.needle.33percent"
        case .lastCommand: return "checkmark.seal"
        case .link: return "antenna.radiowaves.left.and.right"
        case .proximity: return "figure.walk"
        case .lastSeen: return "eye"
        case .sessionQuality: return "waveform"
        }
    }

    private static func rawTile(_ g: ComplicationGauge, s: WatchSnapshot, p: ComplicationPresentation,
                                now: Date, timeZone: TimeZone) -> ComplicationTile {
        func make(_ value: String, _ detail: String, _ fraction: Double? = nil,
                  _ tone: VisualTone = .positive) -> ComplicationTile {
            ComplicationTile(title: g.title, valueText: value, detailText: detail,
                             fraction: fraction, tone: value == "—" ? .neutral : tone, symbol: symbol(g))
        }
        switch g {
        case .battery, .auxiliary, .range:
            let metric: Metric = g == .battery ? .battery : (g == .auxiliary ? .auxiliary : .range)
            let r = p.ring(metric)
            let detail = g == .range
                ? (r.valueText == "—" ? "Menzil —" : "Menzil \(r.valueText) km")
                : "\(g.menuTitle) \(r.valueText)"
            return ComplicationTile(title: g.title, valueText: r.valueText, detailText: detail,
                                    fraction: r.fraction, tone: r.tone, symbol: symbol(g))

        case .charging:
            let battery = valid(s.batteryPercent)
            guard p.isCharging else {
                return make(battery == nil ? "—" : "Yok", "Şarj yok", nil, .neutral)
            }
            guard let battery else { return make("—", "Şarjda · yüzde bilinmiyor") }
            let target = s.chargingTargetPercent.map(Double.init)
            let fraction = target.map { min(1, battery / max(1, $0)) } ?? battery / 100
            return make("%\(Int(battery.rounded()))",
                        chargeText(battery: battery, target: s.chargingTargetPercent), fraction)

        case .chargeFinish:
            guard p.isCharging else { return make("—", "Şarj yok") }
            guard let battery = valid(s.batteryPercent), let target = s.chargingTargetPercent else {
                return make("—", "Hedef ya da yüzde bilinmiyor")
            }
            if battery >= Double(target) { return make("Hedef", "Hedefe ulaşıldı (%\(target))", 1) }
            guard let rate = s.chargingRatePerMinute, rate.isFinite, rate > 0.02 else {
                return make("—", "Hız ölçülüyor; tahmin yok")
            }
            let finish = Date(timeIntervalSince1970: s.updatedAt)
                .addingTimeInterval((Double(target) - battery) / rate * 60)
            let clock = clockText(finish, timeZone: timeZone)
            return make(clock, "~\(clock)'ta %\(target) (tahmin)", min(1, battery / Double(target)))

        case .doors:
            guard s.doorCount > 0 || s.trunkAjar != nil else { return make("—", "Kapı durumu bilinmiyor") }
            let trunkOpen = s.trunkAjar == true
            let doors = s.doorCount > 0 ? s.openDoors : 0
            if doors == 0 && !trunkOpen {
                return make("Kapalı", s.doorCount > 0 ? "Kapılar ve bagaj kapalı" : "Bagaj kapalı", nil, .positive)
            }
            var parts: [String] = []
            if doors > 0 { parts.append("\(doors) kapı açık") }
            if trunkOpen { parts.append("bagaj açık") }
            let value = doors > 0 ? "\(doors) açık" : "Bagaj"
            return make(value, parts.joined(separator: " · ").capitalizedFirst, nil, .warning)

        case .insideTemperature:
            guard let c = finite(s.insideTemperatureC) else { return make("—", "İç sıcaklık —") }
            return make("\(Int(c.rounded()))°", "İç \(decimal(c)) °C", nil, .positive)

        case .outsideTemperature:
            guard let c = finite(s.outsideTemperatureC) else { return make("—", "Dış sıcaklık —") }
            let frost = c <= 3
            return make("\(Int(c.rounded()))°", frost ? "Dış \(decimal(c)) °C · don riski" : "Dış \(decimal(c)) °C",
                        nil, frost ? .warning : .positive)

        case .climate:
            guard let on = s.climateOn, let at = s.climateStatusAt else {
                return make("—", "Klima durumu doğrulanmadı")
            }
            let age = now.timeIntervalSince1970 - at
            let when = ageText(from: Date(timeIntervalSince1970: at), now: now)
            let state = on ? "Açık" : "Kapalı"
            if age > climateFreshness {
                return make(state, "Klima \(state.lowercased()) · \(when) önce doğrulandı (eski)", nil, .warning)
            }
            return make(state, "Klima \(state.lowercased()) · \(when == "az önce" ? "az önce" : when + " önce") doğrulandı",
                        nil, on ? .positive : .neutral)

        case .tire:
            guard let psi = finite(s.tireMinPSI), psi > 0 else { return make("—", "Lastik basıncı —") }
            let position = s.tireMinPosition ?? "En düşük"
            let tone: VisualTone
            let note: String
            switch s.tireMinSeverity {
            case "critical": tone = .negative; note = " · kritik"
            case "low": tone = .warning; note = " · düşük"
            default: tone = .positive; note = ""
            }
            return make("\(Int(psi.rounded()))", "\(position) \(Int(psi.rounded())) psi\(note)", nil, tone)

        case .maintenance:
            guard let due = finite(s.maintenanceDueKM) else { return make("—", "Planlı bakım yok") }
            let name = s.maintenanceTitle ?? "Bakım"
            guard let odo = finite(s.odometerKM) else { return make("—", "\(name) · km bilinmiyor") }
            let remaining = due - odo
            if remaining <= 0 {
                return make("Gecikti", "\(name) · \(grouped(-remaining)) km geçti", nil, .negative)
            }
            return make(compactKM(remaining), "\(name) · \(grouped(remaining)) km kaldı", nil,
                        remaining <= maintenanceWarningKM ? .warning : .positive)

        case .odometer:
            guard let odo = finite(s.odometerKM) else { return make("—", "Kilometre —") }
            return make(compactKM(odo), "\(grouped(odo)) km", nil, .positive)

        case .lastCommand:
            guard let text = s.lastCommandText, !text.isEmpty else { return make("—", "Son komut yok") }
            let lower = text.lowercased()
            if lower.contains("doğrulanamadı") { return make("Belirsiz", text, nil, .warning) }
            if lower.contains("doğrulandı") { return make("Doğrulandı", text, nil, .positive) }
            return make("Bekliyor", text, nil, .neutral)

        case .link:
            if p.isStale { return make("Eski", "iPhone'dan veri gelmiyor · \(ageText(from: Date(timeIntervalSince1970: s.updatedAt), now: now))", nil, .warning) }
            if s.ready { return make("Hazır", "Araç bağlı · komut hazır", nil, .positive) }
            if s.recovering == true { return make("Bağlanıyor", "Yeniden bağlanıyor", nil, .warning) }
            return make("Yok", s.bleState.isEmpty ? "Araç bağlı değil" : s.bleState, nil, .neutral)

        case .proximity:
            return make(s.proximityEnabled ? "Açık" : "Kapalı",
                        "Yaklaşınca aç: \(s.proximityEnabled ? "açık" : "kapalı")", nil,
                        s.proximityEnabled ? .positive : .neutral)

        case .lastSeen:
            guard let text = s.lastSeenText, !text.isEmpty else { return make("—", "Araç henüz görülmedi") }
            let short = text.components(separatedBy: " · ").first?
                .replacingOccurrences(of: " dakika önce", with: " dk")
                .replacingOccurrences(of: " saat önce", with: " sa")
                .replacingOccurrences(of: " gün önce", with: " gün") ?? text
            return make(short, "Son görülme: \(text)", nil, .positive)

        case .sessionQuality:
            guard let text = s.sessionQualityText, !text.isEmpty else { return make("—", "Oturum kaydı yok") }
            let numbers = text.components(separatedBy: " · ").compactMap { part -> Int? in
                Int(part.components(separatedBy: " ").first ?? "")
            }
            guard numbers.count >= 2 else { return make("—", text, nil, .neutral) }
            let (total, weak) = (numbers[0], numbers[1])
            return make("\(weak)/\(total)", "\(text) (zayıf/toplam)", nil,
                        weak * 2 > total ? .warning : .positive)
        }
    }

    // MARK: Biçim yardımcıları

    private static func finite(_ v: Double?) -> Double? {
        guard let v, v.isFinite else { return nil }
        return v
    }

    /// "14,1" — tek ondalık, Türkçe virgül.
    static func decimal(_ v: Double) -> String {
        String(format: "%.1f", v).replacingOccurrences(of: ".", with: ",")
    }

    /// "27.942" — Türkçe binlik ayırıcı.
    static func grouped(_ v: Double) -> String {
        let n = Int(v.rounded())
        let digits = String(abs(n))
        var out = ""
        for (i, ch) in digits.reversed().enumerated() {
            if i > 0 && i % 3 == 0 { out.append(".") }
            out.append(ch)
        }
        return (n < 0 ? "-" : "") + String(out.reversed())
    }

    /// Dar alan: 1.000 altı tam sayı, üstü "2,1b" / "27,9b".
    static func compactKM(_ v: Double) -> String {
        guard v >= 1_000 else { return "\(Int(v.rounded()))" }
        return decimal(v / 1_000) + "b"
    }

    static func clockText(_ date: Date, timeZone: TimeZone) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let c = cal.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }
}

private extension String {
    var capitalizedFirst: String {
        guard let first else { return self }
        return first.uppercased() + dropFirst()
    }
}
