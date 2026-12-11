import Foundation

/// Lastik basıncı günlük geçmişi (özellik #2). Gün × lastik başına **en
/// güncel** ölçüm; en fazla `maxDays` gün. Eksik ölçüm kaydedilmez (0 psi
/// yazılmaz); `AuxiliaryBatteryHistory` ile aynı ilke.
struct TirePressureHistory: Codable, Equatable {
    struct Sample: Codable, Equatable {
        let day: String
        let position: String
        let psi: Double
        let recordedAt: Date
    }

    private(set) var samples: [Sample] = []
    static let maxDays = 30

    mutating func record(position: String, psi: Double?, on date: Date, calendar: Calendar = .current) {
        guard let psi, psi.isFinite, psi > 0 else { return }
        let day = Self.dayKey(date, calendar: calendar)
        let sample = Sample(day: day, position: position, psi: psi, recordedAt: date)
        if let i = samples.firstIndex(where: { $0.day == day && $0.position == position }) {
            guard samples[i].recordedAt <= date else { return }
            samples[i] = sample
        } else {
            samples.append(sample)
        }
        let days = Set(samples.map(\.day)).sorted()
        if days.count > Self.maxDays {
            let keep = Set(days.suffix(Self.maxDays))
            samples.removeAll { !keep.contains($0.day) }
        }
        samples.sort { ($0.day, $0.position) < ($1.day, $1.position) }
    }

    /// Bir lastiğin son `days` gün içindeki ölçümleri (eskiden yeniye).
    func series(position: String, days: Int, today: Date, calendar: Calendar = .current) -> [Sample] {
        guard let start = calendar.date(byAdding: .day, value: -(days - 1), to: today) else { return [] }
        let startKey = Self.dayKey(start, calendar: calendar)
        return samples.filter { $0.position == position && $0.day >= startKey }
    }

    var positions: [String] { Array(Set(samples.map(\.position))).sorted() }

    static func dayKey(_ date: Date, calendar: Calendar) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}

/// Yavaş kaçak kararı: bir lastik pencerede belirgin düşmüş **ve** diğer
/// lastiklerden ayrışmış olmalı. Hava soğuyunca dört lastik birlikte düşer;
/// ikinci şart bunu kaçak sanmayı engeller.
enum TireLeakDetector {
    static let windowDays = 7
    static let minimumDays = 3
    /// Lastiğin kendi düşüşü (psi).
    static let minimumDrop = 2.5
    /// Diğerlerinin ortalama düşüşünden fazlası (psi).
    static let minimumExcessDrop = 2.0

    struct Finding: Equatable {
        let position: String
        let drop: Double
        let latestPSI: Double
        let days: Int
    }

    static func findings(history: TirePressureHistory, today: Date,
                         calendar: Calendar = .current) -> [Finding] {
        var drops: [String: (drop: Double, latest: Double, days: Int)] = [:]
        for position in history.positions {
            let s = history.series(position: position, days: windowDays, today: today, calendar: calendar)
            guard s.count >= minimumDays, let first = s.first, let last = s.last else { continue }
            drops[position] = (first.psi - last.psi, last.psi, s.count)
        }
        // Karşılaştırma için en az bir başka lastik gerekir (tek veri = karar yok).
        guard drops.count >= 2 else { return [] }
        return drops.keys.sorted().compactMap { position in
            guard let own = drops[position], own.drop >= minimumDrop else { return nil }
            let others = drops.filter { $0.key != position }.map(\.value.drop)
            let othersAverage = others.reduce(0, +) / Double(others.count)
            guard own.drop - othersAverage >= minimumExcessDrop else { return nil }
            return Finding(position: position, drop: own.drop, latestPSI: own.latest, days: own.days)
        }
    }

    /// Bildirim metni (VIN yok). `title` lastik konumunun Türkçe adıdır.
    static func message(_ f: Finding, title: String) -> (title: String, body: String) {
        let drop = String(format: "%.1f", f.drop).replacingOccurrences(of: ".", with: ",")
        return ("\(title) lastikte basınç düşüyor",
                "\(f.days) günde −\(drop) psi (şimdi \(Int(f.latestPSI.rounded())) psi); diğer lastikler sabit. Yavaş kaçak olabilir, kontrol ettir.")
    }
}

/// VIN başına kalıcı depo (yalnız basınç değerleri; konum/VIN içeriği yok).
struct TirePressureHistoryStore {
    let defaults: UserDefaults
    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    static func key(vin: String) -> String { "toqdas.tire.history.v1.\(vin.uppercased())" }

    func load(vin: String) -> TirePressureHistory {
        guard let data = defaults.data(forKey: Self.key(vin: vin)),
              let h = try? JSONDecoder().decode(TirePressureHistory.self, from: data) else { return TirePressureHistory() }
        return h
    }

    func save(_ history: TirePressureHistory, vin: String) {
        guard !vin.isEmpty, let data = try? JSONEncoder().encode(history) else { return }
        defaults.set(data, forKey: Self.key(vin: vin))
    }
}
