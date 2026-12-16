// Yakınlık otomasyonunu ev bölgesiyle sınırlama kuralı (saf mantık). Açıkken otomatik
// açma ve kilitleme yalnızca geofence etkinken ve kullanıcı ev bölgesindeyken çalışır.
// Konum bilinmiyorsa (nil) güvenli tarafta kalınır: karar verilmez.

import Foundation

enum ProximityLocationPolicy {
    static let restrictKey = "toqq.proximity.restrictToHome"

    static func allows(restrictToHome: Bool, geofenceEnabled: Bool, insideHome: Bool?) -> Bool {
        guard restrictToHome else { return true }
        return geofenceEnabled && insideHome == true
    }
}
