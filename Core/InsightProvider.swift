import Foundation

/// Sürüş yorumunu üreten yapay zekâ sağlayıcısı. Her sağlayıcının anahtarı ayrı Keychain hesabında.
enum InsightProvider: String, CaseIterable, Identifiable {
    case claude
    case gemini

    var id: String { rawValue }

    var title: String {
        switch self {
        case .claude: return "Claude"
        case .gemini: return "Gemini"
        }
    }

    var keychainAccount: String {
        switch self {
        case .claude: return "anthropic-api-key"
        case .gemini: return "gemini-api-key"
        }
    }

    var keyPlaceholder: String {
        "\(title) API anahtarı"
    }

    func request(apiKey: String, prompt: String, days: [DrivingStatsStore.DailySummary]) throws -> URLRequest {
        switch self {
        case .claude: return try ClaudeInsight.request(apiKey: apiKey, prompt: prompt, days: days)
        case .gemini: return try GeminiInsight.request(apiKey: apiKey, prompt: prompt, days: days)
        }
    }

    func parse(_ data: Data) throws -> String {
        switch self {
        case .claude: return try ClaudeInsight.parse(data)
        case .gemini: return try GeminiInsight.parse(data)
        }
    }
}
