// Toqq Asistan yönlendiricisi (Faz 1). Saf mantık: Foundation dışı bağımlılık yok.
// Türkçe metni mevcut deterministik VoiceCommandParser ile çözer ve üç yola ayırır:
//  - query: salt okunur (durum, sorgu). Komut göndermez.
//  - action: yazma komutu. Çağıran taraf onay kapısını ZORUNLU olarak işletir.
//  - clarify: belirsiz, bilinmeyen veya birden fazla eylem içeren istek. Sessizce
//    tek eyleme indirgenmez; kullanıcıya sorulur.
// Foundation Models yalnızca bu yönlendiricinin üstünde bir öneri katmanı olabilir;
// bu fonksiyonun kararını değiştiremez (Faz 0: model "kilidi açık mı" → lockCar hatası).

import Foundation

public enum AssistantRoute: Equatable, Sendable {
    case query(VoiceCommand)
    case action(VoiceCommand)
    case clarify(reason: ClarifyReason)
}

public enum ClarifyReason: Equatable, Sendable {
    case unknown
    case multipleActions
}

public struct AssistantRouter: Sendable {
    private let parser = VoiceCommandParser()

    public init() {}

    /// Eylem alanları: aynı cümlede birden fazla alan geçerse çoklu eylem sayılır.
    private static let actionDomains: [(name: String, needles: [String])] = [
        ("kilit", ["kilit", "kilid", "kapi"]),
        ("bagaj", ["bagaj"]),
        ("cam", ["cam ", "camlar", "pencere"]),
        ("klima", ["klima", "isit", "sogut"]),
    ]

    public func route(_ raw: String) -> AssistantRoute {
        let result = parser.parseDetailed(raw)
        let text = " " + result.normalizedText + " "
        let command = result.command

        // Birden fazla eylem alanı varsa parser hangisini seçerse seçsin sor.
        let domains = Self.actionDomains.filter { domain in
            domain.needles.contains { text.contains($0) }
        }
        if domains.count > 1 {
            return .clarify(reason: .multipleActions)
        }

        switch command {
        case .unknown, .ambiguous:
            return .clarify(reason: .unknown)
        case .lock, .unlock, .trunk, .windows, .climate:
            return .action(command)
        default:
            return .query(command)
        }
    }
}
