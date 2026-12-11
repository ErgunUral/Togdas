import Foundation

/// Tek okumalık kilit sapmasını süzer.
///
/// Cihaz kaydı (2026-12-11 18:09:52): kilit açıkken araç güç durumu
/// bilinmeyen (`powerState` 2…4 dışı) tek bir paket "Kilitli" gönderdi,
/// 2 sn sonra yine "açık" dedi. Böyle bir okuma ekrana/otomasyona hemen
/// yansımaz: önceki kilit değeri korunur; aynı değer ardışık ikinci kez
/// gelirse ya da güç durumu biliniyorsa kabul edilir. Bekleyen komut
/// doğrulaması varken süzme yapılmaz (komut sonucu gecikmesin).
struct LockFlickerFilter {
    private(set) var candidate: Int?

    enum Decision: Equatable { case accept, hold(previousLocked: Int) }

    static func powerKnown(_ powerState: Int) -> Bool { (2...4).contains(powerState) }

    mutating func decide(previousLocked: Int?, newLocked: Int, powerState: Int,
                         commandPending: Bool) -> Decision {
        guard let previousLocked, previousLocked != newLocked,
              !commandPending, !Self.powerKnown(powerState),
              candidate != newLocked else {
            candidate = nil
            return .accept
        }
        candidate = newLocked
        return .hold(previousLocked: previousLocked)
    }

    mutating func reset() { candidate = nil }
}
