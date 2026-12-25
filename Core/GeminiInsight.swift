import Foundation

/// Gemini ile sürüş yorumu: istek gövdesi ve yanıt ayrıştırma.
/// Ağ çağrısı yapmaz. Veri biçimi ClaudeInsight ile aynıdır (günlük km ve batarya yüzdeleri, VIN yok).
///
/// Model adı Google dokümanlarında tutarlı değil; güncel adı burada tek yerden değiştirin.
enum GeminiInsight {
    static let model = "gemini-3.5-flash"
    static let maxOutputTokens = 1024

    static func endpoint(model: String = GeminiInsight.model) -> URL {
        URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent")!
    }

    static func request(apiKey: String, prompt: String, days: [DrivingStatsStore.DailySummary]) throws -> URLRequest {
        let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ClaudeInsight.Failure.noKey }
        let data = try JSONSerialization.data(withJSONObject: ClaudeInsight.payload(days: days), options: [.sortedKeys])
        let json = String(decoding: data, as: UTF8.self)
        let body: [String: Any] = [
            "systemInstruction": ["parts": [["text": ClaudeInsight.instructions]]],
            "contents": [
                ["role": "user", "parts": [["text": "\(prompt)\n\nVERİ (JSON):\n\(json)"]]]
            ],
            "generationConfig": ["maxOutputTokens": maxOutputTokens]
        ]
        var req = URLRequest(url: endpoint())
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(trimmed, forHTTPHeaderField: "x-goog-api-key")
        req.timeoutInterval = 60
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        return req
    }

    /// İlk adayın metin parçalarını birleştirir.
    static func parse(_ data: Data) throws -> String {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = root["candidates"] as? [[String: Any]] else {
            throw ClaudeInsight.Failure.malformed
        }
        let parts = (candidates.first?["content"] as? [String: Any])?["parts"] as? [[String: Any]] ?? []
        let text = parts
            .compactMap { $0["text"] as? String }
            .joined()
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw ClaudeInsight.Failure.empty }
        return text
    }
}
