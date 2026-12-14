// Faz 2: son 7 günün haftalık özeti (saf mantık). Sürüş km'si günlük sürüş
// kaydından, şarj oturumları geçmiş kaydından gelir. Enerji ve maliyet yüzde
// farkından ve kullanıcı varsayımı kapasite/fiyattan TAHMİN edilir.

import Foundation

struct WeeklySummary: Equatable, Sendable {
    let kilometers: Double
    let chargeSessions: Int
    /// Yüzde bilgisi olan oturumların tahmini enerjisi (kWh); hiçbiri yoksa nil.
    let estimatedKWh: Double?
    let estimatedCost: Double?

    static func make(now: Date,
                            calendar: Calendar,
                            drivingDays: [DrivingLog.Day],
                            sessions: [ChargingHistoryEntry],
                            capacityKWh: Double,
                            pricePerKWh: Double,
                            windowDays: Int = 7) -> WeeklySummary {
        let keys = Set((0..<windowDays).compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: now).map { DrivingLog.dayKey($0, calendar: calendar) }
        })
        let windowStart = now.addingTimeInterval(-TimeInterval(windowDays) * 86_400)

        let km = drivingDays.filter { keys.contains($0.day) }.reduce(0) { $0 + $1.km }

        let recent = sessions.filter { entry in
            let started = Date(timeIntervalSince1970: entry.startedAt)
            return started >= windowStart && started <= now
        }
        let energies: [Double] = recent.compactMap { entry in
            guard let from = entry.startPercent, let to = entry.endPercent, to > from else { return nil }
            return capacityKWh * (min(to, 100) - max(from, 0)) / 100
        }
        let kWh: Double? = energies.isEmpty ? nil : energies.reduce(0, +)
        return WeeklySummary(kilometers: km,
                             chargeSessions: recent.count,
                             estimatedKWh: kWh,
                             estimatedCost: kWh.map { $0 * pricePerKWh })
    }

    var text: String {
        var parts = ["Son 7 gün: \(ExperienceFormat.whole(kilometers)) km sürüş",
                     "\(chargeSessions) şarj oturumu"]
        if let kWh = estimatedKWh, let cost = estimatedCost {
            parts.append("tahmini \(ExperienceFormat.oneDecimal(kWh)) kWh, \(ExperienceFormat.whole(cost)) ₺")
        }
        return parts.joined(separator: ", ") + "."
    }
}

enum AssistantWeeklyQuery {
    /// "bu hafta ne kadar sürdüm", "haftalık özet", "son 7 gün" gibi sorgular.
    static func isWeeklyQuery(_ raw: String) -> Bool {
        let text = VoiceCommandParser.normalize(raw)
        return text.contains("haftalik") || text.contains("bu hafta") || text.contains("son 7 gun")
            || text.contains("hafta ozet")
    }
}
