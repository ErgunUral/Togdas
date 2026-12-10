import Foundation

/// BLE oturum kopmalarında yakınlık döngüsünün (uzak taban şartı) yeniden
/// kurulup kurulmayacağını belirler.
///
/// Neden gerekli: araç BLE oturumunu ~60 sn'de bir kapatıyor. Her kopmada
/// `requireFreshCycle` çalıştığında "önce uzak, sonra yaklaşma" şartı yeniden
/// aranıyor; araç yanındayken "uzak" hiç görülmediği için otomatik açma
/// pratikte hiç çalışmıyordu.
///
/// Kural:
/// - Kopma süresi `resetAfter` altındaysa döngü **korunur** (son teyitli uzak
///   taban + yaklaşma geçişi geçerli kalır),
/// - Kopma süresi `resetAfter` ve üzerindeyse ya da başlangıç zamanı
///   bilinmiyorsa **sıfırlanır** ve yeni uzak taban istenir.
///
/// Bu tip komut göndermez, durum tutmaz; yalnız karar verir.
struct ProximitySessionSplitPolicy {
    /// Bu süreden kısa kopmalarda döngü korunur.
    static let resetAfter: TimeInterval = 120

    /// - Parameters:
    ///   - splitStartedAt: Kopmanın ilk gözlendiği an; nil ise bilinmiyor.
    ///   - now: Karar anı (test edilebilirlik için enjekte edilir).
    /// - Returns: Uzak taban şartı yeniden kurulmalı mı?
    static func shouldResetCycle(splitStartedAt: Date?, now: Date = Date()) -> Bool {
        guard let splitStartedAt else { return true }
        return now.timeIntervalSince(splitStartedAt) >= resetAfter
    }
}
