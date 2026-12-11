import Foundation

/// BLE oturum kurulum sayacı (saatlik kova, 48 saat).
///
/// Neden: evde ~−90 dBm'de araç oturumu dakikada bir kapatıp yeniden
/// kuruluyor; pil maliyeti tahmin değil ölçümle konuşulsun. Tanı günlüğü
/// 2000 olayla ~1,5 saati kapsıyor, 24 saat sayımı için yetmez.
/// Yalnız sayı tutulur; konum/VIN yok.
struct ConnectionCostLedger {
    struct Bucket: Codable, Equatable {
        var hour: Int          // epoch / 3600
        var sessions: Int
        var background: Int
    }

    static let key = "toqdas.ble.cost.v1"
    static let keepHours = 48
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    func buckets() -> [Bucket] {
        guard let data = defaults.data(forKey: Self.key),
              let list = try? JSONDecoder().decode([Bucket].self, from: data) else { return [] }
        return list
    }

    func noteSession(at date: Date = Date(), background: Bool) {
        let hour = Int(date.timeIntervalSince1970 / 3600)
        var list = buckets().filter { $0.hour > hour - Self.keepHours }
        if let i = list.firstIndex(where: { $0.hour == hour }) {
            list[i].sessions += 1
            if background { list[i].background += 1 }
        } else {
            list.append(Bucket(hour: hour, sessions: 1, background: background ? 1 : 0))
        }
        if let data = try? JSONEncoder().encode(list) { defaults.set(data, forKey: Self.key) }
    }

    struct Summary: Equatable {
        let sessions: Int
        let background: Int
        let busiestHourSessions: Int
        /// Ölçümün kapsadığı saat (ilk kovadan şimdiye, en çok 24).
        let coveredHours: Int
    }

    /// Son 24 saat; hiç kayıt yoksa nil ("—", 0 değil).
    func last24h(now: Date = Date()) -> Summary? {
        let hour = Int(now.timeIntervalSince1970 / 3600)
        let recent = buckets().filter { $0.hour > hour - 24 && $0.hour <= hour }
        guard let first = recent.map(\.hour).min() else { return nil }
        return Summary(sessions: recent.reduce(0) { $0 + $1.sessions },
                       background: recent.reduce(0) { $0 + $1.background },
                       busiestHourSessions: recent.map(\.sessions).max() ?? 0,
                       coveredHours: hour - first + 1)
    }

    /// Tanı ekranı metni.
    static func text(_ summary: Summary?) -> String {
        guard let s = summary else { return "Son 24 saat: —" }
        let perHour = Double(s.sessions) / Double(max(1, s.coveredHours))
        let avg = String(format: "%.1f", perHour).replacingOccurrences(of: ".", with: ",")
        return "Son \(s.coveredHours) saat: \(s.sessions) bağlantı (arka planda \(s.background)) · saatte ort. \(avg) · en yoğun saat \(s.busiestHourSessions)"
    }
}
