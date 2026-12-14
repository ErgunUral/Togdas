// Asistan şarj planı bağlantısı: UserDefaults'taki tarife/fiyat ve son araç
// önbelleğindeki pil yüzdesiyle ChargePlanner'ı çağırır. Komut göndermez.

import Foundation

enum AssistantPlanner {
    static let nightStartKey = "toqq.tariff.nightStart"
    static let nightEndKey = "toqq.tariff.nightEnd"
    static let nightPriceKey = "toqq.tariff.nightPrice"

    static let capacityKey = "toqq.battery.kWh"
    static let chargerKey = "toqq.charger.kW"
    static let targetPercent: Double = 80
    static let defaultChargerKW: Double = 11

    static func answer(for text: String = "", now: Date = Date(), defaults: UserDefaults = .standard) -> String {
        guard let snapshot = VehicleWidgetSnapshotStore.load(),
              let battery = snapshot.batteryPercent else {
            return "Araç verisi yok. Toqdas'ı açıp bir kez yenileyin."
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul") ?? .current

        let dayPrice = EnergyPricing(pricePerKWh: defaults.object(forKey: EnergyPricing.storageKey) == nil
            ? nil : defaults.double(forKey: EnergyPricing.storageKey)).pricePerKWh

        var cheap: TariffWindow?
        if defaults.object(forKey: nightStartKey) != nil,
           defaults.object(forKey: nightEndKey) != nil,
           defaults.object(forKey: nightPriceKey) != nil {
            cheap = TariffWindow(startHour: defaults.integer(forKey: nightStartKey),
                                 endHour: defaults.integer(forKey: nightEndKey),
                                 pricePerKWh: defaults.double(forKey: nightPriceKey))
        }

        let capacity = defaults.object(forKey: capacityKey) == nil
            ? DrivingStats.batteryCapacityKWh : defaults.double(forKey: capacityKey)
        let charger = defaults.object(forKey: chargerKey) == nil
            ? defaultChargerKW : defaults.double(forKey: chargerKey)

        let plan = ChargePlanner.plan(now: now, startPercent: battery, targetPercent: targetPercent,
                                      capacityKWh: capacity, chargerKW: charger,
                                      dayPricePerKWh: dayPrice, cheapWindow: cheap,
                                      departure: DepartureParser.parse(text, now: now, calendar: calendar),
                                      calendar: calendar)
        return AssistantPlanQuery.answer(plan: plan, dayPricePerKWh: dayPrice,
                                         hasCheapWindow: cheap != nil, calendar: calendar,
                                         assumptions: .init(capacityKWh: capacity, chargerKW: charger,
                                                            targetPercent: targetPercent),
                                         departure: DepartureParser.parse(text, now: now, calendar: calendar))
    }
}
