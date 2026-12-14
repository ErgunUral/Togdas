// Gece tarifesi giriş doğrulaması (Faz 2). Saf mantık; ekran bunu çağırır.

import Foundation

public enum TariffInputError: Error, Equatable {
    case sameHours
    case invalidPrice
}

public enum TariffInput {
    /// Kullanıcı girdisinden tarife penceresi üretir. Saat aynıysa ya da fiyat
    /// geçersizse (virgül kabul edilir, 0…EnergyPricing.maximumPricePerKWh) hata döner.
    public static func window(startHour: Int, endHour: Int, priceText: String) -> Result<TariffWindow, TariffInputError> {
        guard startHour != endHour else { return .failure(.sameHours) }
        let normalized = priceText.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard let price = Double(normalized), price.isFinite,
              price >= 0, price <= EnergyPricing.maximumPricePerKWh else {
            return .failure(.invalidPrice)
        }
        return .success(TariffWindow(startHour: startHour, endHour: endHour, pricePerKWh: price))
    }
}

public enum VehicleInputError: Error, Equatable {
    case invalidCapacity
    case invalidChargerPower
}

public enum VehicleInput {
    public static let capacityRange: ClosedRange<Double> = 10...200
    public static let chargerRange: ClosedRange<Double> = 1...250

    /// Kapasite (kWh) ve şarj gücü (kW) girdisini doğrular; virgül kabul edilir.
    public static func values(capacityText: String, chargerText: String) -> Result<(capacityKWh: Double, chargerKW: Double), VehicleInputError> {
        guard let capacity = number(capacityText), capacityRange.contains(capacity) else {
            return .failure(.invalidCapacity)
        }
        guard let charger = number(chargerText), chargerRange.contains(charger) else {
            return .failure(.invalidChargerPower)
        }
        return .success((capacity, charger))
    }

    private static func number(_ text: String) -> Double? {
        let normalized = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
        guard let value = Double(normalized), value.isFinite else { return nil }
        return value
    }
}
