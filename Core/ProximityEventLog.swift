// Yakınlık olay geçmişi (saf mantık). Her yaklaşma, uzaklaşma, kilit açma/kapama, reddetme
// ve duraklatma kararı kısa bir satır olarak tutulur. Son olaylar kullanıcıya gösterilir.
// Yalnızca yerel tutulur; VIN içermez.

import Foundation

struct ProximityEvent: Codable, Equatable, Identifiable {
    enum Kind: String, Codable, CaseIterable {
        case approach, departure, unlockSent, unlockGated, unlockFailed
        case lockSent, lockFailed, denied, paused

        var title: String {
            switch self {
            case .approach: return "Yaklaşma algılandı"
            case .departure: return "Uzaklaşma algılandı"
            case .unlockSent: return "Kilit açma gönderildi"
            case .unlockGated: return "Kilit açma bekletildi"
            case .unlockFailed: return "Kilit açma başarısız"
            case .lockSent: return "Kilitleme gönderildi"
            case .lockFailed: return "Kilitleme başarısız"
            case .denied: return "Karar verilmedi"
            case .paused: return "Duraklatıldı"
            }
        }
    }

    let id: UUID
    let at: Date
    let kind: Kind
    let detail: String
}

struct ProximityEventLog: Codable, Equatable {
    static let limit = 30
    private(set) var events: [ProximityEvent] = []

    mutating func add(_ kind: ProximityEvent.Kind, detail: String, at date: Date = Date()) {
        events.insert(ProximityEvent(id: UUID(), at: date, kind: kind, detail: detail), at: 0)
        if events.count > Self.limit {
            events.removeLast(events.count - Self.limit)
        }
    }

    /// En yeni başta, en fazla `count` olay.
    func recent(_ count: Int) -> [ProximityEvent] {
        Array(events.prefix(max(0, count)))
    }
}
