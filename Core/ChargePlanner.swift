// Faz 2: tarife planlama (saf mantık). Verilen hedefe ulaşmak için en ucuz
// başlangıç zamanını seçer. Fiyatlar ve kapasite kullanıcı varsayımıdır;
// araçtan veya faturdan okunmaz. Dış bağımlılık yok; saat dilimi çağıran
// takvimden gelir.

import Foundation

/// Gece/gündüz gibi saat aralıklı tarife. `endHour` hariç; `startHour > endHour`
/// ise aralık gece yarısını geçer (örn. 22–6).
public struct TariffWindow: Equatable, Sendable {
    public let startHour: Int
    public let endHour: Int
    public let pricePerKWh: Double

    public init(startHour: Int, endHour: Int, pricePerKWh: Double) {
        self.startHour = min(max(startHour, 0), 23)
        self.endHour = min(max(endHour, 0), 24)
        self.pricePerKWh = pricePerKWh.isFinite ? max(0, pricePerKWh) : 0
    }

    public func contains(hour: Int) -> Bool {
        if startHour == endHour { return false }
        if startHour < endHour {
            return hour >= startHour && hour < endHour
        }
        return hour >= startHour || hour < endHour
    }
}

public struct ChargePlan: Equatable, Sendable {
    public let startAt: Date
    public let finishAt: Date
    public let energyKWh: Double
    public let cost: Double
}

public enum ChargePlanner {
    /// Başlangıç adımı: 15 dakika. Ufuk: 24 saat.
    static let stepMinutes = 15
    static let horizonMinutes = 24 * 60

    /// En ucuz başlangıcı döndürür. `departure` verilirse şarj o ana kadar
    /// bitmek zorundadır; hiçbir başlangıç sığmıyorsa `nil` döner.
    /// Geçersiz girdide (kapasite, güç, yüzde aralığı) `nil`.
    public static func plan(now: Date,
                            startPercent: Double,
                            targetPercent: Double,
                            capacityKWh: Double,
                            chargerKW: Double,
                            dayPricePerKWh: Double,
                            cheapWindow: TariffWindow?,
                            departure: Date?,
                            calendar: Calendar) -> ChargePlan? {
        guard startPercent.isFinite, targetPercent.isFinite,
              capacityKWh.isFinite, capacityKWh > 0,
              chargerKW.isFinite, chargerKW > 0,
              dayPricePerKWh.isFinite, dayPricePerKWh >= 0,
              startPercent >= 0, targetPercent <= 100, targetPercent > startPercent
        else { return nil }

        let energy = capacityKWh * (targetPercent - startPercent) / 100
        let ratePerMinute = chargerKW / 60
        let minutesNeeded = Int((energy / ratePerMinute).rounded(.up))

        var best: ChargePlan?
        for offset in stride(from: 0, to: horizonMinutes, by: stepMinutes) {
            let start = now.addingTimeInterval(TimeInterval(offset * 60))
            let finish = start.addingTimeInterval(TimeInterval(minutesNeeded * 60))
            if let departure, finish > departure { break }

            var remaining = energy
            var cost = 0.0
            for minute in 0..<minutesNeeded {
                let slice = min(ratePerMinute, remaining)
                remaining -= slice
                let at = start.addingTimeInterval(TimeInterval(minute * 60))
                let hour = calendar.component(.hour, from: at)
                let price = cheapWindow?.contains(hour: hour) == true
                    ? cheapWindow!.pricePerKWh : dayPricePerKWh
                cost += slice * price
            }
            // Strict `<`: eşit maliyette en erken başlangıç kazanır.
            if best == nil || cost < best!.cost {
                best = ChargePlan(startAt: start, finishAt: finish, energyKWh: energy, cost: cost)
            }
        }
        return best
    }
}
