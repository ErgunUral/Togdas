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
