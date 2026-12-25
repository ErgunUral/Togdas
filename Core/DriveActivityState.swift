import Foundation

/// Bugünkü sürüşün canlı etkinlik içeriği (Dynamic Island + kilit ekranı).
/// Km ve batarya yüzdeleri `DrivingStatsStore` günlük kaydından gelir. VIN içermez.
struct DriveActivityState: Codable, Hashable, Sendable {
    var km: Double
    var startPercent: Int?
    var percent: Int?
    var updatedAt: Date

    /// Bu süreden eski içerik "eski" sayılır (ActivityKit staleDate ile aynı).
    static let staleAfter: TimeInterval = 900

    /// Gün içinde harcanan batarya puanı; şarj nedeniyle artmışsa veya veri yoksa nil.
    var usedPoints: Int? {
        guard let startPercent, let percent, startPercent >= percent else { return nil }
        return startPercent - percent
    }

    var kmText: String {
        String(format: "%.1f", km).replacingOccurrences(of: ".", with: ",") + " km"
    }

    static func todayKey(_ now: Date) -> String {
        dayFormatter.string(from: now)
    }

    static func clock(_ date: Date) -> String {
        clockFormatter.string(from: date)
    }

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private static let clockFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.dateFormat = "HH:mm"
        return f
    }()
}
