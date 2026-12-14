// Yolculuk (yola çıkış) saatini Türkçe serbest metinden çıkarır. Saf mantık.
// Desteklenen biçimler: "08:00", "8.30", "saat 8'de", "8'de"; "yarın" ile
// birlikte kullanılırsa ertesi gün. Saat geçmişte kalmışsa sonraki güne alınır.

import Foundation

public enum DepartureParser {
    public static func parse(_ raw: String, now: Date, calendar: Calendar) -> Date? {
        // Saat ayracı (:/.) normalizasyonda boşluğa dönüştüğü için saat ham metinden,
        // "yarın" ise normalize edilmiş metinden okunur.
        let lowered = raw.lowercased(with: Locale(identifier: "tr_TR"))
        guard let (hour, minute) = clock(in: lowered) else { return nil }

        let tomorrow = VoiceCommandParser.normalize(raw).contains("yarin")
        guard var candidate = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: now) else {
            return nil
        }
        if tomorrow {
            candidate = calendar.date(byAdding: .day, value: 1, to: candidate) ?? candidate
        } else if candidate <= now {
            candidate = calendar.date(byAdding: .day, value: 1, to: candidate) ?? candidate
        }
        return candidate
    }

    private static func clock(in text: String) -> (Int, Int)? {
        // Açık saat biçimi varsa, geçersiz olsa bile başka bir sayıya düşmez.
        if let match = firstMatch(#"(\d{1,2})[:.](\d{2})"#, in: text) {
            guard let h = Int(match[1]), let m = Int(match[2]),
                  (0...23).contains(h), (0...59).contains(m) else { return nil }
            return (h, m)
        }
        if let match = firstMatch(#"(\d{1,2})'?(de|da|te|ta)\b"#, in: text),
           let h = Int(match[1]), (0...23).contains(h) {
            return (h, 0)
        }
        return nil
    }

    private static func firstMatch(_ pattern: String, in text: String) -> [String]? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text))
        else { return nil }
        return (0..<match.numberOfRanges).map { i in
            Range(match.range(at: i), in: text).map { String(text[$0]) } ?? ""
        }
    }
}
