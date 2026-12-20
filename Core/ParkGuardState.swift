import Foundation

/// Park koruması (12 V) sayaçları: üst üste park kopmaları ve uygulanan
/// bekleme kademesi.
///
/// Neden ayrı tip: sayaç kuralı `BleLinkCoordinator` içinde yaşıyordu ve App
/// hedefi SwiftPM testlerine açık değil. Kural burada olunca gece döngüsü
/// (kısa arka plan oturumları, RSSI eşiği etrafında gidip gelen sinyal)
/// birim testiyle doğrulanabiliyor.
struct ParkGuardState: Equatable {
    /// Üst üste park kopması sayısı.
    private(set) var weakDrops = 0
    /// Uygulanan bekleme kademesi (her bekleme 2 katına çıkar).
    private(set) var pauseLevel = 0

    /// Bir gerçek oturum kopmasını kaydeder.
    /// - Arka planda kısa oturum ya da zayıf sinyal: sayaç artar.
    /// - Uzun oturum ve ölçülmüş güçlü sinyal: sayaç ve kademe sıfırlanır.
    /// - RSSI de yoksa ve oturum uzun değilse sayaç değişmez (bilgi yok ≠ güçlü sinyal).
    mutating func noteDrop(sessionLength: TimeInterval?, rssi: Int?, isBackground: Bool) {
        let shortBackgroundDrop = isBackground
            && BleBackgroundConnectPolicy.isParkShortSession(sessionLength)
        let weak = rssi.map { $0 <= BleBackgroundConnectPolicy.parkWeakRSSI } ?? false
        if shortBackgroundDrop || weak {
            weakDrops += 1
        } else if rssi != nil {
            weakDrops = 0
            pauseLevel = 0
        }
    }

    /// Bekleme başladığında kademeyi artırır.
    mutating func notePauseStarted() {
        pauseLevel += 1
    }

    /// Ön plana gelme: kullanıcı etkileşimi korumayı sıfırlar.
    mutating func reset() {
        weakDrops = 0
        pauseLevel = 0
    }
}
