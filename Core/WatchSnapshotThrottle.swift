import Foundation

/// Saate gönderilen snapshot darboğazı. WCSession application context her
/// yazım saat tarafında uyanma/widget zaman çizelgesi tazelenmesi yaratır;
/// değer değişmedikçe gönderim yapılmaz. Gösterim değerleri değişse bile
/// minimum aralık korunur (saat uygulaması kapalıyken 30 sn, açık ve canlı
/// kanal varken 5 sn — W6); **önemli** alanlar (bağlantı durumu, komut
/// sonucu) değişirse darboğaza takılmadan hemen gider.
///
/// Parmak izleri çağıran taraf tarafından üretilir (WatchSnapshot
/// extension'ı); bu tip yalnızca kararı verir ve saf/test edilebilir kalır.
struct WatchSnapshotThrottle {
    static let minimumInterval: TimeInterval = 30

    private(set) var lastFingerprint: String?
    private(set) var lastImportantFingerprint: String?
    private(set) var lastSentAt: Date?

    /// İlk çağrı her zaman gönderir.
    mutating func shouldSend(now: Date, fingerprint: String, importantFingerprint: String,
                             minimumInterval: TimeInterval = WatchSnapshotThrottle.minimumInterval) -> Bool {
        if importantFingerprint != lastImportantFingerprint {
            lastImportantFingerprint = importantFingerprint
            lastFingerprint = fingerprint
            lastSentAt = now
            return true
        }
        guard fingerprint != lastFingerprint else { return false }
        if let lastSentAt, now.timeIntervalSince(lastSentAt) < minimumInterval { return false }
        lastFingerprint = fingerprint
        lastSentAt = now
        return true
    }
}

/// Saat ↔ iPhone anlık veri kuralları (W6). Saf; iPhone, saat ve widget
/// aynı eşikleri kullanır.
///
/// Platform gerçeği: "sürekli açık" kanal yoktur. Hedef, veri değiştiğinde
/// saate saniyeler içinde ulaşmasıdır:
/// - Saat uygulaması açıkken (iPhone `isReachable`) canlı mesaj + 5 sn kısma,
///   saat her `pollInterval`'da bir veri ister (saatten gelen mesaj arka
///   plandaki iPhone uygulamasını uyandırır).
/// - Kadranda komplikasyon varken önemli değişiklik komplikasyon öncelikli
///   kanalıyla gider (günlük kota korunur).
enum WatchLiveSyncPolicy {
    /// Canlı kanal varken gösterim değişikliği kısması.
    static let liveMinimumInterval: TimeInterval = 5
    /// Saat uygulaması açıkken iPhone'dan veri isteme aralığı.
    static let pollInterval: TimeInterval = 10
    /// Saat açıldığında/erişim gelince bu yaştan eski veri hemen istenir.
    static let staleRefreshThreshold: TimeInterval = 15
    /// Komplikasyon kanalı kotasından her zaman ayrılan yedek (son
    /// değişiklikler için; kota sıfırlanmadan tükenmesin).
    static let complicationReserve = 5

    static func minimumInterval(liveChannel: Bool) -> TimeInterval {
        liveChannel ? liveMinimumInterval : WatchSnapshotThrottle.minimumInterval
    }

    /// Komplikasyon öncelikli kanalı kullanılmalı mı? Yalnız önemli
    /// değişiklikte, kadranda komplikasyon varken ve kota yedeğin üstündeyken.
    static func shouldPushComplication(previousFingerprint: String?, newFingerprint: String,
                                       complicationEnabled: Bool, remainingTransfers: Int) -> Bool {
        guard complicationEnabled, previousFingerprint != nil,
              previousFingerprint != newFingerprint else { return false }
        return remainingTransfers > complicationReserve
    }

    /// Saatteki bağlantı göstergesi. `age` = verinin iPhone'dan çıktığından
    /// beri geçen süre; nil = hiç veri yok.
    static func linkStatusText(reachable: Bool, age: TimeInterval?) -> String {
        guard let age else { return reachable ? "Canlı · veri bekleniyor" : "iPhone bekleniyor" }
        let ageText = shortAge(age)
        return reachable ? "Canlı · \(ageText)" : "iPhone uygulaması uykuda · son veri \(ageText)"
    }

    static func shortAge(_ age: TimeInterval) -> String {
        let a = max(0, age)
        if a < 60 { return "\(Int(a)) sn" }
        if a < 3_600 { return "\(Int(a / 60)) dk" }
        return "\(Int(a / 3_600)) sa"
    }
}

/// Yaklaşma ön bildirimi (özellik #9): iPhone yakınlık otomasyonuyla kilit
/// açma isteği gönderdiğinde saat, doğrulama gelmeden önce "Kilit
/// açılıyor…" der. Kapıya varmadan sonucun yolda olduğunu bilirsin.
/// Komut göndermez; yalnız iPhone'un komut kaydını okur.
enum ApproachUnlockNotice {
    static let title = "Kilit açılıyor…"
    static let body = "Yaklaşma algılandı; iPhone kilit açma isteği gönderdi. Sonuç doğrulanınca bildirilir."
    /// Bu yaştan eski veri (ör. uygulama açılışında gelen eski kayıt) duyurulmaz.
    static let maxAge: TimeInterval = 60
    static let lastNotifiedKey = "toqdas.watch.approachNotice.lastText"

    /// Kayıt "Otomatik kilit açma (yakınlık) · doğrulama yok · HH:mm" mı?
    static func isPending(_ text: String?) -> Bool {
        guard let t = text?.lowercased() else { return false }
        return t.contains("(yakınlık)") && t.contains("kilit açma") && t.contains("doğrulama yok")
    }

    /// Duyurulmalı mı? Bekleyen kayıt, taze veri ve daha önce duyurulmamış
    /// (kayıt metni saat içerir; aynı istek bir kez duyurulur).
    static func shouldAnnounce(lastCommandText: String?, snapshotAge: TimeInterval,
                               lastAnnouncedText: String?) -> Bool {
        guard isPending(lastCommandText), snapshotAge >= 0, snapshotAge <= maxAge else { return false }
        return lastCommandText != lastAnnouncedText
    }
}

extension WatchSnapshot {
    /// Komplikasyon öncelikli kanalını hak eden değişikliklerin parmak izi:
    /// kilit, kapı/bagaj, şarj başlangıç/bitiş, komut sonucu, 12 V kritikliği.
    /// Batarya yüzdesi/sıcaklık gibi yavaş değerler bilinçli dışarıda (kota).
    var complicationPushFingerprint: String {
        let auxCritical = AuxiliaryBatteryPolicy.assess(auxiliaryBatteryPercent)?.isCritical ?? false
        return [
            locked.map { String($0) } ?? "n",
            String(openDoors),
            trunkAjar.map { String($0) } ?? "n",
            chargingActive.map { String($0) } ?? "n",
            lastCommandText ?? "n",
            String(auxCritical)
        ].joined(separator: "|")
    }
}
