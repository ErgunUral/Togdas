// Sesle ayar girişi (Asistan): "gece tarifem 22 ile 6 arası kilovatı 4,20",
// "şarj gücüm 7,4 kilovat", "batarya kapasitem 60 kilovat saat".
// Saf mantık. Değerleri yalnızca ayrıştırır; doğrulama TariffInput/VehicleInput'ta.

import Foundation

enum AssistantSetting: Equatable {
    case tariff(startHour: Int, endHour: Int, pricePerKWh: Double)
    case chargerKW(Double)
    case capacityKWh(Double)
}

enum AssistantSettingsParser {
    static func parse(_ raw: String) -> AssistantSetting? {
        let lowered = raw.lowercased(with: Locale(identifier: "tr_TR"))
        let text = VoiceCommandParser.normalize(raw)
        let numbers = numbers(in: lowered)

        if text.contains("tarife") || (text.contains("gece") && text.contains("arasi")) {
            guard numbers.count >= 3, let start = Int(exactly: numbers[0]), let end = Int(exactly: numbers[1]) else {
                return nil
            }
            return .tariff(startHour: start, endHour: end, pricePerKWh: numbers[2])
        }
        guard let value = numbers.first else { return nil }
        if text.contains("kapasite") || text.contains("kilovat saat") || text.contains("kwh") {
            return .capacityKWh(value)
        }
        if text.contains("sarj gucu") || text.contains("kilovat") || text.contains(" kw") {
            return .chargerKW(value)
        }
        return nil
    }

    /// Metindeki sayıları sırayla çıkarır; "4,20" ve "4.20" ondalık sayı sayılır.
    static func numbers(in text: String) -> [Double] {
        guard let regex = try? NSRegularExpression(pattern: #"\d+(?:[.,]\d+)?"#) else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        return regex.matches(in: text, range: range).compactMap { match in
            Range(match.range, in: text).flatMap {
                Double(String(text[$0]).replacingOccurrences(of: ",", with: "."))
            }
        }
    }
}
