import Foundation

/// Togg bulut sorgularının (araç durumu, klima durumu) ne zaman yapılacağı.
///
/// Cihaz kaydı (2026-12-12): pano döngüleri uygulama arka plandayken de
/// (BLE uyanmalarıyla) araç durumunu 30 sn'de, klima durumunu ~95 sn'de bir
/// sorguluyordu — gece boyunca. Sunucunun bu sorguları araca (TCU) iletip
/// iletmediği bilinmiyor; iletiyorsa araç uyanık kalır ve 12 V tükenir.
/// Kural: yalnız uygulama **ön plandayken** sorgulanır; klima kapalıyken
/// seyrek (5 dk), açıkken ya da işlem sürerken sık (60 sn).
enum CloudPollPolicy {
    static let liveInterval: TimeInterval = 30
    static let climateActiveInterval: TimeInterval = 60
    static let climateIdleInterval: TimeInterval = 300

    static func shouldPollLive(appActive: Bool) -> Bool { appActive }

    /// Klima sorgusunun bekleme süresi; arka planda nil (sorgu yok).
    static func climateInterval(appActive: Bool, climateOn: Bool, busy: Bool) -> TimeInterval? {
        guard appActive else { return nil }
        return (climateOn || busy) ? climateActiveInterval : climateIdleInterval
    }
}
