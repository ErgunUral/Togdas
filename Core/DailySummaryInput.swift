// Günlük özet için model girdisi: yalnız bugünkü olay satırları, VIN ve uzun
// token temizliği, satır/karakter sınırı. Saf mantık (Foundation Models App'te).
// Model yalnız bu metni görür; VIN, token ya da seId/no değeri girdiye girmez.

import Foundation

public enum DailySummaryInput {
    public static let maxLines = 60
    public static let maxCharacters = 4_000
    static let lineLimit = 160

    public struct Entry: Equatable, Sendable {
        public let date: Date
        public let message: String
        public init(date: Date, message: String) {
            self.date = date
            self.message = message
        }
    }

    public struct Built: Equatable, Sendable {
        public let text: String
        public let lineCount: Int
        public var isEmpty: Bool { lineCount == 0 }
    }

    /// Bugünün (takvim gününün) olaylarını eskiden yeniye sıralar, temizler, sınırlar.
    public static func build(_ entries: [Entry], now: Date, calendar: Calendar = .current) -> Built {
        let today = entries
            .filter { calendar.isDate($0.date, inSameDayAs: now) }
            .sorted { $0.date < $1.date }
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.dateFormat = "HH:mm"
        var lines = today.map { "\(formatter.string(from: $0.date)) \(sanitize($0.message))" }
        lines = Array(lines.suffix(maxLines))
        var text = lines.joined(separator: "\n")
        if text.count > maxCharacters {
            text = String(text.suffix(maxCharacters))
            lines = text.components(separatedBy: "\n")
        }
        return Built(text: text, lineCount: lines.count)
    }

    /// Modele giden talimat: kısa, Türkçe, yalnız verilen satırlara dayalı.
    public static let instructions = """
    Sen bir araç uygulamasının günlük özetini yazarsın. Yalnızca verilen olay satırlarındaki bilgiyi kullan. \
    Sayı, saat ya da olay uydurma; satırlarda olmayan bir şeyi söyleme. Komut ya da işlem önerme. \
    2-3 kısa Türkçe cümle yaz.
    """

    /// Girdi satırlarından kullanıcı istemi.
    public static func prompt(for built: Built) -> String {
        "Bugünün olayları (saat ve olay):\n\(built.text)\n\nBu olaylardan kısa bir günlük özet yaz."
    }

    /// VIN (17 karakter, I/O/Q yok) ve uzun token benzeri dizileri çıkarır.
    static func sanitize(_ message: String) -> String {
        var s = message
        s = replacing(s, pattern: "[A-HJ-NPR-Z0-9]{17}", with: "[gizli]")
        s = replacing(s, pattern: "[A-Za-z0-9+/=_\\-]{20,}", with: "[gizli]")
        s = replacing(s, pattern: "(seId|no|vin|token)=\\S+", with: "$1=[gizli]", caseInsensitive: true)
        if s.count > lineLimit { s = String(s.prefix(lineLimit)) + "…" }
        return s
    }

    private static func replacing(_ s: String, pattern: String, with template: String,
                                  caseInsensitive: Bool = false) -> String {
        let options: NSRegularExpression.Options = caseInsensitive ? [.caseInsensitive] : []
        guard let re = try? NSRegularExpression(pattern: pattern, options: options) else { return s }
        return re.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: template)
    }
}
