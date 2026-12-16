// Yakınlık otomasyonunu geçici olarak duraklatma kuralları (saf mantık). Duraklatma
// yalnızca bellekte tutulur: uygulama yeniden açıldığında sona erer; böylece unutulmuş
// bir duraklatma özelliği kalıcı olarak kapatmaz.

import Foundation

enum ProximityPause {
    static let options: [(label: String, seconds: TimeInterval)] = [
        ("1 saat", 3_600),
        ("8 saat", 28_800),
    ]

    static func isPaused(until: Date?, now: Date) -> Bool {
        guard let until else { return false }
        return now < until
    }

    static func remainingText(until: Date, now: Date) -> String {
        let minutes = max(1, Int((until.timeIntervalSince(now) / 60).rounded(.up)))
        if minutes < 60 { return "\(minutes) dk kaldı" }
        return "\(minutes / 60) sa \(minutes % 60) dk kaldı"
    }
}
