import Foundation

/// BLE bağlantısı koptuğunda ne yapılacağına karar veren saf kural kümesi.
///
/// `BleLinkCoordinator` içindeki karar mantığı buradan okunur; böylece
/// görev/Combine karmaşası olmadan birim test edilebilir. Politika yalnızca
/// *karar* üretir: durum yazma, kayıt ve `ble.start` çağrısı koordinatörde kalır.
struct BleReconnectPolicy {
    static let maxAttempts = 8
    static let pairingMaxAttempts = 30
    static let pairingInterval: TimeInterval = 20
    static let stableInterval: TimeInterval = 60
    static let foregroundCooldown: TimeInterval = 3
    static let maxDelay: TimeInterval = 15
    /// Sinyal zayıfken (son RSSI bu değerin altında) geri çekilme uzatılır:
    /// araç kenarında kısa aralıklı deneme döngüsü radyo/pil yükünü artırır.
    /// Android .57 tarafındaki "taze uygun reklam + backoff sonrası bağlantı"
    /// kapısının iOS karşılığı; doğrudan yeniden bağlanma kısayolu korunur.
    static let weakSignalThreshold = -85
    static let weakSignalDelayFactor = 2.0
    static let weakMaxDelay: TimeInterval = 30
    /// Art arda bu kadar zayıf sinyal kopmasından sonra denemeler seyreltilir:
    /// araçtan uzaktayken 8 denemelik döngü radyoyu/pili boşa yoruyordu.
    static let weakDropLimit = 3
    static let weakCooldownDelay: TimeInterval = 60
    /// Derin zayıflık: cihaz kanıtı (2026-11-17) ort. −93 dBm'de oturumlar
    /// 14–59 sn'de düşerken döngü her dakika tekrarlanıyordu (gece boyu
    /// radyo/pil yükü). Ardışık bu kadar zayıf kopmada aralık 120 sn'ye
    /// çıkar; ön plan/yaklaşma anında toparlanır (sayaç sıfırlanır).
    static let deepWeakDropLimit = 5
    static let deepWeakCooldownDelay: TimeInterval = 120

    /// Kopma bildiriminde koordinatörün uygulayacağı tek eylem.
    enum Action: Equatable {
        /// İlk "bağlı değil" yayını: kopma sayılmaz.
        case ignore
        /// Onarım gerekiyor; yalnızca durum metni gösterilir.
        case repair(String)
        /// Araç anahtarı yok; seyrek eşleştirme denemesi planlanır.
        case pairingWait
        /// Eşleştirme denemeleri tükendi; kullanıcıya gerekçe gösterilir.
        case pairingExhausted(String)
        /// Kullanıcıya yalnızca durum metni gösterilir, bağlanma denenmez.
        case showStatus(String)
        /// Radyo kapalı: sayaç tüketilmez, radyo açılınca yeniden bağlanılır.
        case waitForRadio(String)
        /// Geri çekilmeli yeniden bağlanma planlanır.
        case reconnect(delay: TimeInterval, attempt: Int)
        /// Deneme sınırı aşıldı.
        case stopped(String)
    }

    /// 1,5 · 2^(n-1) sn; en fazla 15 sn.
    static func backoffDelay(attempt: Int) -> TimeInterval {
        guard attempt > 0 else { return 0 }
        return min(pow(2.0, Double(attempt - 1)) * 1.5, maxDelay)
    }

    /// Son ölçülen RSSI zayıfsa temel geri çekilme uzatılır (×2, üst sınır 30 sn);
    /// güçlü sinyal ya da bilinmeyen RSSI'da davranış birebir korunur.
    /// Üst üste `weakDropLimit` zayıf kopmada 60 sn, `deepWeakDropLimit`
    /// kopmada 120 sn seyrelir (kullanıcı ön plana gelince sayaç sıfırlanır;
    /// bkz. `handleForeground`).
    static func reconnectDelay(attempt: Int, lastRSSI: Int?,
                               consecutiveWeakDrops: Int = 0) -> TimeInterval {
        guard attempt > 0 else { return 0 }
        let base = backoffDelay(attempt: attempt)
        if consecutiveWeakDrops >= deepWeakDropLimit { return deepWeakCooldownDelay }
        if consecutiveWeakDrops >= weakDropLimit { return weakCooldownDelay }
        guard let lastRSSI, lastRSSI < weakSignalThreshold else { return base }
        return min(base * weakSignalDelayFactor, weakMaxDelay)
    }

    static func action(
        connectedBefore: Bool,
        awaitingConnection: Bool,
        needsRepair: Bool,
        repairStatus: String,
        pairingRequired: Bool,
        autoConnectEnabled: Bool,
        radioAvailable: Bool,
        radioFailureStatus: String?,
        attempts: Int,
        pairingAttempts: Int,
        lastRSSI: Int? = nil,
        consecutiveWeakDrops: Int = 0
    ) -> Action {
        // Combine aboneliği mevcut değeri hemen yayınlar; ilk kopma sayılmaz.
        guard connectedBefore || awaitingConnection else { return .ignore }
        if needsRepair { return .repair(repairStatus) }
        if pairingRequired {
            guard pairingAttempts < pairingMaxAttempts else {
                return .pairingExhausted(
                    "Araç eşleştirmesi tamamlanmadı. Araç ekranından eşleştirmeyi başlatıp yeniden deneyin."
                )
            }
            return .pairingWait
        }
        guard autoConnectEnabled else {
            return connectedBefore ? .ignore : .showStatus("")
        }
        guard radioAvailable else {
            return .waitForRadio(radioFailureStatus ?? "Bluetooth kapalı")
        }
        guard attempts < maxAttempts else {
            return .stopped(
                "Otomatik yeniden bağlanma durdu (\(maxAttempts) deneme). Araç yakınında Bluetooth'u kapatıp açıp yeniden deneyin."
            )
        }
        let attempt = attempts + 1
        return .reconnect(
            delay: reconnectDelay(attempt: attempt, lastRSSI: lastRSSI,
                                  consecutiveWeakDrops: consecutiveWeakDrops),
            attempt: attempt
        )
    }

    /// Eşleşme onarımı gerekiyorsa bağlantı **yalnız** kullanıcı onayıyla
    /// başlatılır. Otomatik yollar (geri çekilme, ön plan, yakınlık) onarım
    /// kilidini açamaz; araç eşleşmeyi sildiyse her deneme aynı iOS hatasına
    /// çarpar ve sonsuz `pairing_lost` döngüsü oluşur.
    static func shouldStartConnection(needsRepair: Bool, clearRepair: Bool) -> Bool {
        !needsRepair || clearRepair
    }

    /// Uygulama öne geldiğinde bekleyen geri çekilme atlanmalı mı?
    static func shouldRetryOnForeground(
        autoConnectEnabled: Bool,
        radioAvailable: Bool,
        stateDisconnectedOrFailed: Bool,
        sinceLastStart: TimeInterval?,
        hasPendingTimerOrDisconnected: Bool
    ) -> Bool {
        guard autoConnectEnabled, radioAvailable, stateDisconnectedOrFailed else { return false }
        if let sinceLastStart, sinceLastStart < foregroundCooldown { return false }
        return hasPendingTimerOrDisconnected
    }
}

/// Arka planda araca yaklaşınca bağlanma (yaklaş-aç Faz 2).
///
/// iOS'ta zaman aşımı olmayan `connect(_:)` isteği uygulama arka planda ve
/// askıdayken de beklemede kalır; araç reklamı duyulunca sistem bağlanır
/// ve uygulamayı uyandırır (`bluetooth-central`). Arka planda filtresiz
/// tarama sonuç vermez, `Task.sleep` geri çekilmesi de askıda çalışmaz.
/// Bu yüzden arka planda: bekçi yok, gecikme yok — bekleyen bağlantı.
/// Ön plan davranışı **değişmez** (4 sn bekçi, politika gecikmesi).
enum BleBackgroundConnectPolicy {
    /// Ön planda doğrudan bağlanma bekçisi.
    static let foregroundConnectWatchdog: TimeInterval = 4

    /// Doğrudan bağlanma bekçisi süresi; arka planda nil (bekleyen bağlantı).
    static func connectWatchdog(isBackground: Bool) -> TimeInterval? {
        isBackground ? nil : foregroundConnectWatchdog
    }

    /// Kopma sonrası yeniden bağlanma gecikmesi. Arka planda bilinen araç
    /// varsa hemen bekleyen bağlantı kurulur (iOS bekletir; pil maliyeti
    /// radyo tarafında, döngü yok). Aksi halde politika gecikmesi aynen.
    static func reconnectDelay(policyDelay: TimeInterval, isBackground: Bool,
                               hasKnownPeripheral: Bool) -> TimeInterval {
        (isBackground && hasKnownPeripheral) ? 0 : policyDelay
    }

    // MARK: Park koruması (12 V)

    /// Bu RSSI ve altı "araç uzakta park" sayılır (evde ~−90…−99 dBm görüldü).
    static let parkWeakRSSI = -85
    /// Üst üste bu kadar park kopmasından sonra koruma devreye girer.
    static let parkWeakDropsToPause = 2
    /// Bu süreden kısa arka plan oturumu "park kopması" sayılır. Araç her
    /// ~60 sn'de oturumu kapatıyor; sinyal −80/−87 arasında gidip geldiği için
    /// yalnız RSSI'a bakan sayaç hiç 2'ye ulaşmıyordu (2026-12-20 gece kaydı).
    static let parkShortSession: TimeInterval = 120
    static let parkBasePause: TimeInterval = 15 * 60
    static let parkMaxPause: TimeInterval = 30 * 60

    /// Kısa arka plan oturumu, park kopması sayılmalı mı?
    static func isParkShortSession(_ sessionLength: TimeInterval?) -> Bool {
        guard let sessionLength, sessionLength.isFinite else { return false }
        return sessionLength < parkShortSession
    }

    /// Arka planda araç uzakta park hâlindeyken yeniden bağlanma beklemesi;
    /// koruma gerekmiyorsa nil. Sayaç (`consecutiveWeakDrops`) çağıranda tutulur:
    /// zayıf sinyalli ya da arka planda kısa oturumlu kopmalar artırır.
    ///
    /// Cihaz kaydı (2026-12-12 00:00–08:00): telefon evde (−93 dBm) iken
    /// araç oturumu 60 sn'de kapattı, telefon hemen yeniden bağlandı →
    /// saatte ~60 tam el sıkışma, araç gece boyunca uyanık kaldı; kullanıcı
    /// 12 V'ta %31 düşüş ve çalışmayan araç bildirdi. Her bağlantı aracın
    /// anahtar modülünü uyandırır; bu yüzden zayıf sinyalde bağlantı
    /// seyreltilir. Ön plan, komut ya da uzun oturum korumayı sıfırlar.
    static func parkPause(isBackground: Bool, consecutiveWeakDrops: Int,
                          pauseLevel: Int) -> TimeInterval? {
        guard isBackground, consecutiveWeakDrops >= parkWeakDropsToPause else { return nil }
        let factor = pow(2.0, Double(max(0, pauseLevel)))
        return min(parkBasePause * factor, parkMaxPause)
    }

    /// Bilinen çevrebirimin iOS tarafındaki durumu (CBPeripheralState ile
    /// birebir; Core'u CoreBluetooth'a bağlamamak için ayrı).
    enum KnownLinkState { case disconnected, connecting, connected, disconnecting }

    /// Bilinen araca doğrudan bağlanılabilir mi?
    ///
    /// Cihaz kaydı (2026-12-11 18:15): iOS uygulamayı arka planda kapatıp
    /// restore ile yeniden başlattı; geri alınan araç `connecting`
    /// durumundaydı (iOS'un sürdürdüğü bekleyen bağlantı). Eski kural yalnız
    /// `disconnected` kabul ettiği için taramaya düşüldü; arka planda tarama
    /// sonuç vermedi ve 7 dk bağlantı kurulamadı. `connecting`/`connected`
    /// aynı istek yeniden verilerek sahiplenilir (CoreBluetooth'ta zararsız);
    /// yalnız `disconnecting` beklenir.
    static func canReuse(_ state: KnownLinkState) -> Bool {
        state != .disconnecting
    }
}

/// Son bağlanılan aracın CoreBluetooth tanıtıcısı (VIN başına). Uygulama
/// yeniden açıldığında/restore edildiğinde `retrievePeripherals` ile tarama
/// yapmadan bekleyen bağlantı kurulabilsin. Yalnız UUID saklanır; anahtar,
/// sertifika ya da konum yok.
struct KnownPeripheralStore {
    let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    static func key(vin: String) -> String { "toqdas.ble.peripheral.v1.\(vin.uppercased())" }

    func identifier(vin: String) -> UUID? {
        guard !vin.isEmpty, let raw = defaults.string(forKey: Self.key(vin: vin)) else { return nil }
        return UUID(uuidString: raw)
    }

    func save(_ identifier: UUID, vin: String) {
        guard !vin.isEmpty else { return }
        defaults.set(identifier.uuidString, forKey: Self.key(vin: vin))
    }

    func clear(vin: String) {
        guard !vin.isEmpty else { return }
        defaults.removeObject(forKey: Self.key(vin: vin))
    }
}
