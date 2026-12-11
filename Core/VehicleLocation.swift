import Foundation

/// "Aracım nerede" (özellik #4) — sunucu koordinatının gösterim kararı.
///
/// Kurallar (invariant):
/// - Konum **yalnız sunucudan**; istemci adres çözümlemesi (geocoding) yok.
/// - Widget/komplikasyon/saat verisine yazılmaz.
/// - Geçersiz koordinat (nil, sonlu değil, aralık dışı, tam 0,0) gösterilmez;
///   "bilgi yok" uydurma bir noktaya dönüştürülmez.
struct VehicleLocation: Equatable {
    let latitude: Double
    let longitude: Double
    let updatedAt: Date?

    /// Bu yaştan eski konum "eski olabilir" notuyla gösterilir.
    static let staleAfter: TimeInterval = 86_400

    static func make(latitude: Double?, longitude: Double?, updatedAt: Date?) -> VehicleLocation? {
        guard let latitude, let longitude, latitude.isFinite, longitude.isFinite,
              (-90...90).contains(latitude), (-180...180).contains(longitude),
              !(latitude == 0 && longitude == 0) else { return nil }
        return VehicleLocation(latitude: latitude, longitude: longitude, updatedAt: updatedAt)
    }

    func ageText(now: Date) -> String {
        guard let updatedAt else { return "zamanı bilinmiyor" }
        let s = max(0, now.timeIntervalSince(updatedAt))
        if s < 60 { return "az önce" }
        if s < 3_600 { return "\(Int(s / 60)) dk önce" }
        if s < 86_400 { return "\(Int(s / 3_600)) sa önce" }
        return "\(Int(s / 86_400)) gün önce"
    }

    func isStale(now: Date) -> Bool {
        guard let updatedAt else { return true }
        return now.timeIntervalSince(updatedAt) > Self.staleAfter
    }

    /// Kart alt satırı: "Bulut konumu · 12 dk önce" (+ eski notu).
    func caption(now: Date) -> String {
        var text = "Bulut konumu · \(ageText(now: now))"
        if isStale(now: now) { text += " · eski olabilir" }
        return text
    }
}
