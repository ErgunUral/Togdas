import Foundation

/// Claude ile sürüş yorumu: istek gövdesi ve yanıt ayrıştırma.
/// Ağ çağrısı yapmaz; istek nesnesini üretir ve yanıtı çözer, böylece test edilebilir.
///
/// Gizlilik: gövdeye yalnızca gün, km ve batarya yüzdesi girer. VIN ve konum girmez.
enum ClaudeInsight {
    static let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!
    static let apiVersion = "2026-10-21"
    static let model = "claude-sonnet-5-5"
    static let maxTokens = 1024

    /// Kısa sürüşlerde yüzde düşüşü gürültülüdür (ölçüm eşiği).
    static let minimumMeasuredKm: Double = 20

    static let instructions = """
    Türkçe, kısa ve somut yaz. Sayıları yalnızca verilen veriden al, uydurma.
    Tahminleri tahmin olarak belirt. Şarj süreleri ve sıcaklık bilinmiyor; bunları varsayma.
    """

    enum Failure: Error, Equatable {
        case noKey
        case http(Int)
        case malformed
        case empty
    }

    /// Verilen günlerden özet sayılar üretir: toplam km ve ölçülen tüketim.
    static func aggregate(_ days: [DrivingStatsStore.DailySummary]) -> (totalKm: Double, ratePer100km: Double?, highDays: [String]) {
        let total = days.reduce(0) { $0 + $1.km }
        let measured = days.filter { day in
            guard day.km >= minimumMeasuredKm, let s = day.startPercent, let e = day.endPercent else { return false }
            return e < s
        }
        let drop = measured.reduce(0) { $0 + ($1.startPercent ?? 0) - ($1.endPercent ?? 0) }
        let kmMeasured = measured.reduce(0) { $0 + $1.km }
        guard kmMeasured > 0 else { return (total, nil, []) }
        let rate = drop / kmMeasured * 100
        let high = measured.filter { day in
            let r = ((day.startPercent ?? 0) - (day.endPercent ?? 0)) / day.km * 100
            return r > rate * 1.5
        }.map(\.date)
        return (total, rate, high)
    }

    static func payload(days: [DrivingStatsStore.DailySummary]) -> [String: Any] {
        let agg = aggregate(days)
        var out: [String: Any] = [
            "toplam_km": (agg.totalKm * 10).rounded() / 10,
            "yuksek_tuketim_gunleri": agg.highDays,
            "gunler": days.map { d -> [String: Any] in
                var row: [String: Any] = ["gun": d.date, "km": (d.km * 10).rounded() / 10]
                if let s = d.startPercent { row["baslangic_yuzde"] = s }
                if let e = d.endPercent { row["bitis_yuzde"] = e }
                return row
            }
        ]
        if let rate = agg.ratePer100km {
            out["olculen_tuketim_puan_100km"] = (rate * 10).rounded() / 10
        }
        return out
    }

    static func request(apiKey: String, prompt: String, days: [DrivingStatsStore.DailySummary]) throws -> URLRequest {
        let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw Failure.noKey }
        let data = try JSONSerialization.data(withJSONObject: payload(days: days), options: [.sortedKeys])
        let json = String(decoding: data, as: UTF8.self)
        let body: [String: Any] = [
            "model": model,
            "max_tokens": maxTokens,
            "system": instructions,
            "messages": [
                ["role": "user", "content": "\(prompt)\n\nVERİ (JSON):\n\(json)"]
            ]
        ]
        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(apiVersion, forHTTPHeaderField: "anthropic-version")
        req.setValue("Bearer \(trimmed)", forHTTPHeaderField: "Authorization")
        req.timeoutInterval = 60
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        return req
    }

    /// Yanıttaki metin parçalarını birleştirir.
    static func parse(_ data: Data) throws -> String {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = root["content"] as? [[String: Any]] else {
            throw Failure.malformed
        }
        let text = content
            .filter { ($0["type"] as? String) == "text" }
            .compactMap { $0["text"] as? String }
            .joined()
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw Failure.empty }
        return text
    }
}
