// Sesle girilen ayarı kaydeder (tarife, şarj gücü, batarya kapasitesi). Değerler
// TariffSettingsView ile aynı UserDefaults anahtarlarına ve aynı doğrulamaya gider.
// Araç komutu değildir; araca bir şey göndermez.

import Foundation

enum AssistantSettingsApply {
    static func apply(_ setting: AssistantSetting, defaults: UserDefaults = .standard) -> String {
        switch setting {
        case let .tariff(start, end, price):
            switch TariffInput.window(startHour: start, endHour: end, priceText: String(price)) {
            case .failure(.sameHours):
                return "Başlangıç ve bitiş saati aynı olamaz."
            case .failure(.invalidPrice):
                return "Gece fiyatı 0 ile \(Int(EnergyPricing.maximumPricePerKWh)) ₺ arasında olmalı."
            case .success(let window):
                defaults.set(window.startHour, forKey: AssistantPlanner.nightStartKey)
                defaults.set(window.endHour, forKey: AssistantPlanner.nightEndKey)
                defaults.set(window.pricePerKWh, forKey: AssistantPlanner.nightPriceKey)
                return "Gece tarifesi kaydedildi: \(window.startHour):00 ile \(window.endHour):00 arası, \(ExperienceFormat.twoDecimals(window.pricePerKWh)) ₺ kilovat saat."
            }
        case let .chargerKW(kw):
            guard VehicleInput.chargerRange.contains(kw) else {
                return "Şarj gücü \(Int(VehicleInput.chargerRange.lowerBound))–\(Int(VehicleInput.chargerRange.upperBound)) kilovat arasında olmalı."
            }
            defaults.set(kw, forKey: AssistantPlanner.chargerKey)
            return "Şarj gücü \(ExperienceFormat.oneDecimal(kw)) kilovat olarak kaydedildi."
        case let .capacityKWh(kwh):
            guard VehicleInput.capacityRange.contains(kwh) else {
                return "Batarya kapasitesi \(Int(VehicleInput.capacityRange.lowerBound))–\(Int(VehicleInput.capacityRange.upperBound)) kilovat saat arasında olmalı."
            }
            defaults.set(kwh, forKey: AssistantPlanner.capacityKey)
            return "Batarya kapasitesi \(ExperienceFormat.oneDecimal(kwh)) kilovat saat olarak kaydedildi."
        }
    }
}
