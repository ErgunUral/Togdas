import Foundation

/// Cihaz günlüğüne yazılan metinlerden kişisel tanımlayıcıları ayıklar.
///
/// Neden gerekli: araç API yolları VIN içeriyor (ör. `/DriveExperience/<VIN>`).
/// `print` çıktısı Xcode konsoluna ve tanı paylaşımlarına gidebildiği için
/// VIN düz metin olarak sızıyordu. VIN 17 karakterlik, I/O/Q harfleri olmayan
/// bir kodur; bu desene uyan her parça maskelenir.
enum LogRedaction {
    private static let vinPattern: NSRegularExpression? = try? NSRegularExpression(pattern: "[A-HJ-NPR-Z0-9]{17}")

    /// VIN benzeri parçaları `…VIN` ile değiştirir; son 4 karakter korunur
    /// (sorun ayıklamada hangi aracın olduğu ayırt edilebilsin).
    static func redactVIN(in text: String) -> String {
        guard let vinPattern else { return text }
        let range = NSRange(text.startIndex..., in: text)
        var result = text
        let matches = vinPattern.matches(in: text, range: range).reversed()
        for match in matches {
            guard let swiftRange = Range(match.range, in: result) else { continue }
            let vin = String(result[swiftRange])
            result.replaceSubrange(swiftRange, with: "…" + vin.suffix(4))
        }
        return result
    }
}
