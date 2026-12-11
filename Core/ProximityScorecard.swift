import Foundation

/// Yaklaş-aç karnesi: her yaklaşmanın sonucu (7 gün, en çok 200 olay).
///
/// Neden: "yaklaşınca açmıyor / geç açıyor" şikâyeti tanı günlüğünden
/// (yalnız ~1,5 saat) izlenemiyordu. Her yaklaşma tek satır sonuç bırakır;
/// süre "ilk yakın örnek → açma komutu" olarak ölçülür (eski ölçüm döngü
/// tabanı yoksa "none" yazıyordu). VIN/konum yok.
struct ProximityScorecard {
    enum Outcome: String, Codable, CaseIterable {
        case unlockSent, alreadyOpen, waitingFarBaseline, staleTelemetry,
             powerBlocked, duplicate, denied, notStarted
    }

    struct Event: Codable, Equatable {
        let at: Date
        let outcome: Outcome
        let latencyMs: Int?
    }

    static let key = "toqdas.proximity.scorecard.v1"
    static let keepDays: TimeInterval = 7 * 86_400
    static let maxEvents = 200
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    func events() -> [Event] {
        guard let data = defaults.data(forKey: Self.key),
              let list = try? JSONDecoder().decode([Event].self, from: data) else { return [] }
        return list
    }

    func note(_ outcome: Outcome, latencyMs: Int? = nil, at date: Date = Date()) {
        var list = events().filter { date.timeIntervalSince($0.at) <= Self.keepDays }
        list.append(Event(at: date, outcome: outcome, latencyMs: latencyMs))
        if list.count > Self.maxEvents { list.removeFirst(list.count - Self.maxEvents) }
        if let data = try? JSONEncoder().encode(list) { defaults.set(data, forKey: Self.key) }
    }

    struct Summary: Equatable {
        let approaches: Int
        let unlocks: Int
        let medianLatencyMs: Int?
        let topMiss: Outcome?
    }

    func summary(now: Date = Date()) -> Summary? {
        let recent = events().filter { now.timeIntervalSince($0.at) <= Self.keepDays }
        guard !recent.isEmpty else { return nil }
        let sent = recent.filter { $0.outcome == .unlockSent }
        let latencies = sent.compactMap(\.latencyMs).sorted()
        let misses = Dictionary(grouping: recent.filter { $0.outcome != .unlockSent && $0.outcome != .alreadyOpen },
                                by: \.outcome)
        let top = misses.max { a, b in a.value.count != b.value.count ? a.value.count < b.value.count : a.key.rawValue > b.key.rawValue }?.key
        return Summary(approaches: recent.count, unlocks: sent.count,
                       medianLatencyMs: latencies.isEmpty ? nil : latencies[latencies.count / 2],
                       topMiss: top)
    }

    static func label(_ outcome: Outcome) -> String {
        switch outcome {
        case .unlockSent: return "açma gönderildi"
        case .alreadyOpen: return "zaten açıktı"
        case .waitingFarBaseline: return "önce uzaklaşma görülmedi"
        case .staleTelemetry: return "araç durumu eski"
        case .powerBlocked: return "araç çalışır durumda"
        case .duplicate: return "çift komut engellendi"
        case .denied: return "güvenlik kuralı engelledi"
        case .notStarted: return "komut başlatılamadı"
        }
    }

    static func text(_ s: Summary?) -> String {
        guard let s else { return "Son 7 gün: —" }
        let latency = s.medianLatencyMs.map {
            String(format: "%.1f", Double($0) / 1000).replacingOccurrences(of: ".", with: ",") + " sn"
        } ?? "—"
        var text = "Son 7 gün: \(s.approaches) yaklaşma · \(s.unlocks) açma · ortanca süre \(latency)"
        if let miss = s.topMiss { text += " · en sık kaçırma: \(label(miss))" }
        return text
    }
}
