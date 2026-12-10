import Foundation

/// Park hatırlatıcısı politikası: araç park halindeyken (kilitli + şarj yok +
/// standby) belirli bir süre sonra yerel bildirim üretir. Core katmanı yalnızca
/// karar verir; bildirim gönderimi uygulama katmanındadır (test edilebilirlik).
enum ParkReminderPolicy {
    /// Varsayılan park hatırlatma süresi (saat).
    static let defaultHours = 4
    /// Kullanıcının seçebileceği süreler.
    static let allowedHours = [2, 4, 6]

    /// Araç park halinde mi? Kilitli + şarj yok + standby (powerState 2).
    /// powerState bilinmiyorsa (nil) park sayılmaz (yanlış bildirim riski).
    static func isParked(locked: Bool?, charging: Bool, powerState: Int?) -> Bool {
        guard locked == true, !charging else { return false }
        return powerState == 2
    }

    /// Park oturumu anahtarı: aynı oturumda tekrar bildirim üretilmesin.
    static func sessionKey(vin: String, startedAt: Date) -> String {
        "toqdas.parkreminder.session.\(vin).\(Int(startedAt.timeIntervalSince1970))"
    }

    /// Geçerli süre seçimi (izin verilen listede değilse varsayılan).
    static func clampedHours(_ hours: Int) -> Int {
        allowedHours.contains(hours) ? hours : defaultHours
    }
}