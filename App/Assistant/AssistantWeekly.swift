// Haftalık özet bağlantısı: VIN'e göre sürüş günlüğü ve şarj geçmişini okur,
// WeeklySummary ile metin üretir. Komut göndermez.

import Foundation

enum AssistantWeekly {
    static func answer(vin: String, now: Date = Date(), defaults: UserDefaults = .standard) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul") ?? .current

        let days = DrivingLogStore(defaults: defaults).load(vin: vin).days
        let sessions = ChargingSessionStore(defaults: defaults).load(vin: vin).history
        let capacity = defaults.object(forKey: AssistantPlanner.capacityKey) == nil
            ? DrivingStats.batteryCapacityKWh : defaults.double(forKey: AssistantPlanner.capacityKey)
        let price = EnergyPricing(pricePerKWh: defaults.object(forKey: EnergyPricing.storageKey) == nil
            ? nil : defaults.double(forKey: EnergyPricing.storageKey)).pricePerKWh

        let summary = WeeklySummary.make(now: now, calendar: calendar, drivingDays: days,
                                         sessions: sessions, capacityKWh: capacity, pricePerKWh: price)
        return summary.text + " Enerji ve maliyet tahminidir."
    }
}
