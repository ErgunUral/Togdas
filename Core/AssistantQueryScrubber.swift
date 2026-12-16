// Dış servise (web araması ya da bulut modeli) gönderilmeden önce soru metninden
// araca ve kişiye özgü verileri çıkarır. Saf mantık: yalnızca Foundation.

import Foundation

public enum AssistantQueryScrubber {
    public static let placeholder = "[gizli]"

    /// Sıra önemli değil; her desen bağımsız olarak uygulanır.
    private static let patterns: [String] = [
        // Şasi numarası (VIN): 17 karakter, I/O/Q hariç büyük harf ve rakam.
        #"\b[A-HJ-NPR-Z0-9]{17}\b"#,
        // Türk plakası biçimi: 06 FFR 757, 34ABC123.
        #"\b\d{2}\s?[A-Za-z]{1,3}\s?\d{2,4}\b"#,
        // Koordinat çifti: 39.98706, 32.58549.
        #"[-+]?\d{1,3}\.\d{3,}\s*,\s*[-+]?\d{1,3}\.\d{3,}"#,
        // E-posta adresi.
        #"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}"#,
        // Telefon veya TC kimlik benzeri uzun sayılar.
        #"\b\d{10,11}\b"#,
    ]

    /// Metindeki kişisel ve araca özgü parçaları yer tutucuyla değiştirir.
    public static func scrub(_ text: String) -> String {
        var result = text
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
            let range = NSRange(result.startIndex..., in: result)
            result = regex.stringByReplacingMatches(in: result, range: range, withTemplate: placeholder)
        }
        return result
    }
}
