import Foundation
import WatchConnectivity
import Combine
import WidgetKit
#if os(watchOS)
import WatchKit
#endif

/// Saatten iPhone'a gönderilen kilit isteği. Komut kimliği, hedef araç ve son
/// kullanma zamanı taşır; iPhone tarafı süresi geçmiş isteği çalıştırmaz.
struct WatchCommandRequest: Codable {
    let id: String
    let action: String
    let vin: String
    let createdAt: TimeInterval
    let expiresAt: TimeInterval

    var isExpired: Bool { Date().timeIntervalSince1970 > expiresAt }
    var isLock: Bool { action == "lock" }
}

struct WatchCommandResult: Codable {
    let id: String
    let status: String
    let message: String
    let at: TimeInterval
}

/// Saate giden, yalnızca gösterim amaçlı araç anlık görüntüsü.
/// Token, sertifika veya özel anahtar bu kanaldan geçmez.
// Only display metadata and command requests cross this channel. Tokens and
// digital-key material stay off it.
final class WatchLink: NSObject, ObservableObject, WCSessionDelegate, @unchecked Sendable {
    @Published private(set) var vehicleNames: [String] = []
    @Published private(set) var updatedAt: Date?
    @Published private(set) var snapshot: WatchSnapshot?
    @Published private(set) var lastResult: WatchCommandResult?
    @Published private(set) var status = "Telefonla eşitleme bekleniyor"
    @Published private(set) var reachable = false
    @Published private(set) var installed = false

    /// iPhone tarafında ayarlanır; istek ana iş parçacığında işlenir.
    var commandHandler: ((WatchCommandRequest, @escaping (WatchCommandResult) -> Void) -> Void)?
    /// Saatten gelen "veriyi yenile" isteği; iPhone yeni snapshot yayınlar.
    var refreshHandler: (() -> Void)?

    private var context: [String: Any] = ["schema": 1]
    private var lastSnapshotLogAt: Date?
    private var lastReloadedFingerprint: String?
    private var lastReloadAt: Date?
    private var snapshotsSinceLog = 0
    private enum CacheKey {
        static let snapshot = "toqdas.watch.snapshot.v1"
        static let names = "toqdas.watch.vehicleNames.v1"
        static let updatedAt = "toqdas.watch.updatedAt.v1"
    }

    private var isWatch: Bool {
        #if os(watchOS)
        return true
        #else
        return false
        #endif
    }

    override init() {
        super.init()
        loadCachedState()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
        // Aktivasyon başarısız olursa 2 sn sonra yeniden dene (sadece watch tarafında).
        if isWatch {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                guard let self, WCSession.default.activationState != .activated else { return }
                WCSession.default.activate()
            }
        }
    }

    /// Saat, iPhone erişilemezken son bilinen anlık görüntüyü gösterebilsin.
    /// Yalnızca gösterim verisi saklanır; anahtar, token veya komut kuyruğu yok.
    private func loadCachedState() {
        guard isWatch else { return }
        let defaults = UserDefaults.standard
        if let data = defaults.data(forKey: CacheKey.snapshot),
           let decoded = try? JSONDecoder().decode(WatchSnapshot.self, from: data) {
            snapshot = decoded
        }
        if let names = defaults.stringArray(forKey: CacheKey.names) {
            vehicleNames = names
        }
        if let stamp = defaults.object(forKey: CacheKey.updatedAt) as? Double {
            updatedAt = Date(timeIntervalSince1970: stamp)
        }
        if snapshot != nil {
            status = "Son bilinen veri yüklendi; iPhone bekleniyor"
        }
    }

    private func cache(_ context: [String: Any]) {
        guard isWatch else { return }
        let defaults = UserDefaults.standard
        if let data = context["snapshot"] as? Data,
           let decoded = try? JSONDecoder().decode(WatchSnapshot.self, from: data) {
            defaults.set(data, forKey: CacheKey.snapshot)
            // Complication köprüsü: VIN'siz kopya app group'a yazılır
            // (entitlement yoksa sessiz no-op). Sonra zaman çizelgesi
            // tazelenir; complication yalnız gösterim verisi taşır ve
            // VIN'i hiçbir görünüm kullanmaz (iPhone widget kuralıyla
            // aynı ilke). Saat cache'i gerçek VIN'i korur (komut isteği).
            if let complicationData = try? JSONEncoder().encode(decoded.complicationCopy) {
                WatchComplicationStore.saveSnapshotData(complicationData)
            }
            // W6 canlı akışta aynı veri context + canlı mesajla iki kez ve
            // ~10 sn'de bir gelir; komplikasyon yenileme bütçesi sınırlı.
            // Zaman çizelgesi yalnız gösterilen değer değişince tazelenir
            // (göreli yaş metni WidgetKit'te kendiliğinden ilerler).
            // Değer değişmese de en geç 15 dk'da bir tazelenir: aksi halde
            // eski zaman çizelgesindeki "updatedAt + 1 sa → Eski veri"
            // kaydı, veri güncelken kadranı "eski" gösterirdi.
            let fingerprint = decoded.displayFingerprint
            let reloadDue = lastReloadAt.map { Date().timeIntervalSince($0) >= 900 } ?? true
            if fingerprint != lastReloadedFingerprint || reloadDue {
                lastReloadedFingerprint = fingerprint
                lastReloadAt = Date()
                WidgetCenter.shared.reloadAllTimelines()
            }
            // Saat tanısı: veri gerçekten geldi mi? (VIN yazılmaz). W6 canlı
            // akışı ~10 sn'de bir veri getirir; 40 satırlık halka tampon
            // dolmasın diye dakikada bir yazılır (sayaçla).
            snapshotsSinceLog += 1
            let now = Date()
            if lastSnapshotLogAt.map({ now.timeIntervalSince($0) >= 60 }) ?? true {
                WatchDiagnostics.log("snapshot alındı (\(snapshotsSinceLog) adet)")
                lastSnapshotLogAt = now
                snapshotsSinceLog = 0
            }
        }
        if let names = context["vehicles"] as? [String] {
            defaults.set(names, forKey: CacheKey.names)
        }
        if let stamp = context["updatedAt"] as? Double {
            defaults.set(stamp, forKey: CacheKey.updatedAt)
        }
    }

    private func clearCachedState() {
        guard isWatch else { return }
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: CacheKey.snapshot)
        defaults.removeObject(forKey: CacheKey.names)
        defaults.removeObject(forKey: CacheKey.updatedAt)
        // Complication eski veri göstermesin; zaman çizelgesi boş girdiyle
        // tazelenir.
        WatchComplicationStore.clear()
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: - iPhone tarafı

    func publish(names: [String]) {
        context["vehicles"] = names
        context["signedOut"] = names.isEmpty
        context["updatedAt"] = Date().timeIntervalSince1970
        flush()
    }

    func publish(snapshot: WatchSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        context["snapshot"] = data
        context["signedOut"] = false
        context["updatedAt"] = Date().timeIntervalSince1970
        flush()
        sendLive()
        pushComplicationIfImportant(snapshot)
    }

    /// iPhone: saat uygulaması açık ve erişilebilirse canlı kanal var.
    var isLiveChannel: Bool {
        guard !isWatch, WCSession.isSupported() else { return false }
        let session = WCSession.default
        return session.activationState == .activated && session.isReachable
    }

    /// Canlı kanal (W6): saat uygulaması açıkken veri saniyeler içinde
    /// ulaşsın. Application context ayrıca yazılmıştır (yedek kanal).
    private func sendLive() {
        guard isLiveChannel, context["snapshot"] != nil else { return }
        var message = context
        message["type"] = "snapshot"
        nonisolated(unsafe) let payload = message
        WCSession.default.sendMessage(payload, replyHandler: nil) { [weak self] _ in
            DispatchQueue.main.async { self?.noteSync("live_failed") }
        }
    }

    private var lastComplicationFingerprint: String?

    /// Kadranda komplikasyon varken önemli değişiklik öncelikli kanalla
    /// gider; saat uygulaması kapalıyken bile kadran saniyeler içinde
    /// güncellenir. Günlük kota yedeğiyle korunur (W6).
    private func pushComplicationIfImportant(_ snapshot: WatchSnapshot) {
        #if os(iOS)
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated else { return }
        let fingerprint = snapshot.complicationPushFingerprint
        defer { lastComplicationFingerprint = fingerprint }
        guard WatchLiveSyncPolicy.shouldPushComplication(
            previousFingerprint: lastComplicationFingerprint,
            newFingerprint: fingerprint,
            complicationEnabled: session.isComplicationEnabled,
            remainingTransfers: session.remainingComplicationUserInfoTransfers) else { return }
        var info = context
        info["type"] = "snapshot"
        session.transferCurrentComplicationUserInfo(info)
        noteSync("complication_push · kalan \(session.remainingComplicationUserInfoTransfers)")
        #endif
    }

    private func flush() {
        guard !isWatch, WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated else {
            noteSync("not_activated")
            return
        }
        do {
            try session.updateApplicationContext(context)
            status = "Saat için güncel veri hazır"
            noteSync("sent")
            print("[WATCH] context sent snapshot=\(context["snapshot"] != nil) vehicles=\((context["vehicles"] as? [String])?.count ?? 0) reachable=\(session.isReachable)")
        } catch {
            status = "Saat eşitlemesi bekliyor"
            noteSync("error: \(error.localizedDescription)")
            print("[WATCH] context send failed: \(error.localizedDescription)")
        }
    }

    /// Telefon tarafında saat eşitlemesinin sonucu. Cihazda "neden saat
    /// verisi eski" sorusunu yanıtlar: oturum etkin değil mi, gönderim mi
    /// başarısız? (`toqdas.watch.sync.v1`)
    private func noteSync(_ outcome: String) {
        let session = WCSession.isSupported() ? WCSession.default : nil
        var details: [String: Any] = [
            "at": Date().timeIntervalSince1970,
            "outcome": outcome,
            "activation": session?.activationState.rawValue ?? -1,
            "reachable": session?.isReachable ?? false,
            "hasSnapshot": context["snapshot"] != nil,
        ]
        #if os(iOS)
        details["installed"] = session?.isWatchAppInstalled ?? false
        details["paired"] = session?.isPaired ?? false
        #endif
        UserDefaults.standard.set(details, forKey: "toqdas.watch.sync.v1")
    }

    // MARK: - Saat tarafı

    /// Kilit isteğini iPhone'a iletir. Yalnızca telefon erişilebilirse gönderir;
    /// kuyruğa alınmış eski komut asla iletilmez.
    func request(_ action: String, vin: String) {
        guard WCSession.isSupported() else {
            report(WatchCommandResult(id: "", status: "unavailable",
                                      message: "Saat bağlantısı desteklenmiyor.",
                                      at: Date().timeIntervalSince1970))
            return
        }
        let session = WCSession.default
        guard session.activationState == .activated else {
            report(WatchCommandResult(id: "", status: "unavailable",
                                      message: "Saat bağlantısı hazır değil; birkaç saniye sonra tekrar deneyin.",
                                      at: Date().timeIntervalSince1970))
            return
        }
        let now = Date().timeIntervalSince1970
        // iPhone uygulaması arka plandayken canlı kanal yok; istek tek kez
        // kuyruklu kanala bırakılır (retry yok). Süresi içinde ulaşmazsa
        // iPhone dürüstçe "istek zaman aşımına uğradı" der.
        let live = session.isReachable
        let lifetime = live ? WatchCommandPolicy.directLifetime : WatchCommandPolicy.queuedLifetime
        let request = WatchCommandRequest(id: UUID().uuidString, action: action, vin: vin,
                                          createdAt: now, expiresAt: now + lifetime)
        guard let data = try? JSONEncoder().encode(request) else { return }
        status = request.isLock ? "Kilit isteği gönderiliyor…"
            : action.hasPrefix("proximity") ? "Otomasyon isteği gönderiliyor…"
            : "Açma isteği gönderiliyor…"
        guard live else {
            do {
                try session.transferUserInfo(["type": "command", "payload": data])
                status = "iPhone arka planda; istek iletildi. Sonuç birkaç saniye gecikebilir."
                WatchDiagnostics.log("komut kuyruğa alındı (arka plan)")
            } catch {
                report(WatchCommandResult(id: request.id, status: "unavailable",
                                          message: "İstek iletilemedi: \(error.localizedDescription)",
                                          at: Date().timeIntervalSince1970))
            }
            return
        }
        session.sendMessage(["type": "command", "payload": data]) { [weak self] reply in
            guard let self else { return }
            let result = (reply["payload"] as? Data)
                .flatMap { try? JSONDecoder().decode(WatchCommandResult.self, from: $0) }
            DispatchQueue.main.async {
                if let result {
                    self.report(result)
                } else {
                    self.status = "Telefondan geçersiz yanıt"
                }
            }
        } errorHandler: { [weak self] error in
            DispatchQueue.main.async {
                self?.report(WatchCommandResult(id: request.id, status: "unavailable",
                                                message: "İstek iletilemedi: \(error.localizedDescription)",
                                                at: Date().timeIntervalSince1970))
            }
        }
    }

    /// Saatten "güncel veri gönder" isteği. Kuyruk yok: yalnızca telefon
    /// erişilebilirse gönderilir; cevap gelmezse durum metni bilgilendirir.
    func requestRefresh() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated else {
            status = "Saat bağlantısı henüz hazır değil."
            WatchDiagnostics.log("yenileme reddedildi · oturum etkin değil")
            return
        }
        guard session.isReachable else {
            // Tazeleme isteği zararsız/idempotenttir: canlı bağlantı yoksa
            // kuyruklu kanal kullanılır; telefon uygulaması uyandığında
            // teslim edilir. KOMUTLAR kuyruksuz kalır (invariant korunur).
            do {
                try session.transferUserInfo(["type": "refresh"])
                status = "Tazeleme istendi; iPhone uygulaması uyandığında veri gelir."
                WatchDiagnostics.log("yenileme kuyruklandı (transferUserInfo)")
            } catch {
                status = "Veri yenilenemiyor: \(error.localizedDescription)"
                WatchDiagnostics.log("yenileme kuyruklama başarısız")
            }
            return
        }
        status = "Güncel veri isteniyor…"
        WatchDiagnostics.log("yenileme istendi")
        session.sendMessage(["type": "refresh"], replyHandler: { _ in }, errorHandler: { [weak self] error in
            DispatchQueue.main.async {
                WatchDiagnostics.log("yenileme iletilemedi")
                self?.status = "Veri isteği iletilemedi: \(error.localizedDescription)"
            }
        })
    }

    /// Saat uygulaması açıkken düzenli, sessiz veri isteği (W6). Yalnız canlı
    /// kanal varsa gider; kuyruk yok, durum metni ve tanı günlüğü kirletilmez.
    /// Saatten gelen mesaj arka plandaki iPhone uygulamasını uyandırır.
    func requestLiveRefresh() {
        guard isWatch, WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated else { liveStats.inactive += 1; logLiveStatsIfDue(); return }
        guard session.isReachable else { liveStats.unreachable += 1; logLiveStatsIfDue(); return }
        liveStats.sent += 1
        session.sendMessage(["type": "refresh"], replyHandler: { [weak self] _ in
            DispatchQueue.main.async { self?.liveStats.replies += 1 }
        }, errorHandler: { [weak self] _ in
            DispatchQueue.main.async { self?.liveStats.failed += 1 }
        })
        logLiveStatsIfDue()
    }

    /// W6 tanısı: canlı akışın hangi halkada koptuğunu kanıtlamak için
    /// dakikada bir özet (VIN/değer yok).
    private struct LiveStats {
        var sent = 0, replies = 0, failed = 0, unreachable = 0, inactive = 0, liveReceived = 0
    }
    private var liveStats = LiveStats()
    private var liveStatsLoggedAt: Date?

    private func logLiveStatsIfDue() {
        let now = Date()
        guard liveStatsLoggedAt.map({ now.timeIntervalSince($0) >= 60 }) ?? true else { return }
        defer { liveStatsLoggedAt = now; liveStats = LiveStats() }
        guard liveStatsLoggedAt != nil else { return }
        let s = liveStats
        WatchDiagnostics.log("canlı: istek \(s.sent) yanıt \(s.replies) hata \(s.failed) erişilemez \(s.unreachable) pasif \(s.inactive) canlı veri \(s.liveReceived)")
    }

    private func report(_ result: WatchCommandResult) {
        lastResult = result
        status = result.message
        // Yalnız durum kodu; mesaj metni uzun olduğu için günlüğe yazılmaz.
        WatchDiagnostics.log("komut sonucu: \(result.status)")
    }

    // MARK: - Gelen veri

    private func accept(_ context: [String: Any]) {
        if context["signedOut"] as? Bool == true {
            snapshot = nil
            vehicleNames = []
            updatedAt = nil
            clearCachedState()
            status = "Telefondan çıkış yapıldı"
            return
        }
        if let names = context["vehicles"] as? [String] {
            vehicleNames = names
        }
        if let stamp = context["updatedAt"] as? Double {
            updatedAt = Date(timeIntervalSince1970: stamp)
        }
        if let data = context["snapshot"] as? Data,
           let decoded = try? JSONDecoder().decode(WatchSnapshot.self, from: data) {
            snapshot = decoded
            #if os(watchOS)
            announceApproachUnlockIfNeeded(decoded)
            #endif
        }
        cache(context)
        print("[WATCH] context received snapshot=\(snapshot != nil) names=\(vehicleNames.count) keys=\(context.keys.sorted())")
        if let snapshot {
            if reachable {
                status = snapshot.ready ? "iPhone bağlı; komut hazır" : "iPhone bağlı; anahtar hazır değil"
            } else {
                status = "Son bilinen veri; iPhone’a ulaşılamıyor"
            }
        } else {
            status = "Telefondan alınan son araç listesi"
        }
    }

    #if os(watchOS)
    /// #9 Yaklaşma ön bildirimi: iPhone yakınlıkla kilit açma isteği
    /// gönderdiğinde (doğrulama gelmeden) hafif titreşim + "Kilit açılıyor…".
    /// Saat uygulaması arka plandayken de çalışır (bu katman komplikasyon
    /// kanalıyla uyanır). "Komut sesi" ayarına uyar; aynı istek bir kez.
    private func announceApproachUnlockIfNeeded(_ snapshot: WatchSnapshot) {
        let defaults = UserDefaults.standard
        let age = Date().timeIntervalSince1970 - snapshot.updatedAt
        guard ApproachUnlockNotice.shouldAnnounce(
            lastCommandText: snapshot.lastCommandText, snapshotAge: age,
            lastAnnouncedText: defaults.string(forKey: ApproachUnlockNotice.lastNotifiedKey)) else { return }
        defaults.set(snapshot.lastCommandText, forKey: ApproachUnlockNotice.lastNotifiedKey)
        guard WatchSoundSettings.isEnabled(.command) else {
            WatchDiagnostics.log("yaklaşma ön bildirimi · ses kapalı")
            return
        }
        WKInterfaceDevice.current().play(.directionUp)
        NotificationPoster.post(
            NotificationPoster.Draft(identifier: "toqdas.watch.approachNotice",
                                     title: ApproachUnlockNotice.title, body: ApproachUnlockNotice.body),
            using: SystemNotificationPoster())
        WatchDiagnostics.log("yaklaşma ön bildirimi · gönderildi")
    }
    #endif

    /// Kuyruklu tazeleme isteği (saat canlı bağlantı bulamadığında).
    /// Komut kanalından farklıdır: teslim saatleri umursamaz, telefon
    /// uygulaması uyanır. Birden çok kuyruklu istek zararsızdır;
    /// yayımlama tarafındaki darboğaz tekrarlarını yutar.
    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String : Any] = [:]) {
        let type = userInfo["type"] as? String
        let payload = userInfo["payload"] as? Data

        // Saat: arka plan isteğinin sonucu kuyruklu kanaldan gelir.
        if isWatch {
            if type == "snapshot" {
                // Komplikasyon öncelikli kanalı (W6): uygulama kapalıyken de
                // gelir; cache + app group + zaman çizelgesi tazelenir.
                nonisolated(unsafe) let ctx = userInfo
                DispatchQueue.main.async { [weak self] in
                    WatchDiagnostics.log("komplikasyon kanalı: veri alındı")
                    self?.accept(ctx)
                }
                return
            }
            guard type == "result", let payload,
                  let result = try? JSONDecoder().decode(WatchCommandResult.self, from: payload) else { return }
            DispatchQueue.main.async { [weak self] in
                WatchDiagnostics.log("komut sonucu (kuyruk): \(result.status)")
                self?.report(result)
            }
            return
        }

        if type == "refresh" {
            DispatchQueue.main.async { [weak self] in
                self?.refreshHandler?()
            }
            return
        }

        // iPhone arka planda uyandırıldı: istek kuyruklu kanaldan geldi.
        guard type == "command", let payload,
              let request = try? JSONDecoder().decode(WatchCommandRequest.self, from: payload) else { return }
        guard let handler = commandHandler else {
            replyInBackground(WatchCommandResult(id: request.id, status: "unavailable",
                                                 message: "Telefon tarafı hazır değil.",
                                                 at: Date().timeIntervalSince1970))
            return
        }
        DispatchQueue.main.async { [weak self] in
            handler(request) { result in
                self?.replyInBackground(result)
            }
        }
    }

    /// Canlı kanal yokken sonuç: saat uygulaması uyandığında iletilir.
    private func replyInBackground(_ result: WatchCommandResult) {
        guard let data = try? JSONEncoder().encode(result) else { return }
        try? WCSession.default.transferUserInfo(["type": "result", "payload": data])
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        #if os(iOS)
        print("[WATCH] activation=\(activationState.rawValue) paired=\(session.isPaired) installed=\(session.isWatchAppInstalled) reachable=\(session.isReachable) error=\(error?.localizedDescription ?? "—")")
        #else
        print("[WATCH] activation=\(activationState.rawValue) companionInstalled=\(session.isCompanionAppInstalled) reachable=\(session.isReachable) error=\(error?.localizedDescription ?? "—")")
        #endif
        let reachable = session.isReachable
        #if os(iOS)
        let installed = session.isWatchAppInstalled
        #endif
        let hasError = error != nil
        let errDesc = error?.localizedDescription ?? "bilinmeyen hata"
        nonisolated(unsafe) let receivedCtx = session.receivedApplicationContext
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.reachable = reachable
            if self.isWatch {
                WatchDiagnostics.log("oturum \(hasError ? "hatalı" : "etkin") · erişilebilir=\(reachable ? "evet" : "hayır")")
            }
            #if os(iOS)
            self.installed = installed
            #endif
            if hasError {
                self.status = "Saat bağlantısı kurulamadı: \(errDesc)"
                return
            }
            if self.isWatch {
                self.accept(receivedCtx)
            } else {
                self.flush()
            }
        }
    }

    #if os(iOS)
    /// Saat uygulaması kurulduğunda/kaldırıldığında oturum yeniden başlatılmadan
    /// haber verilir; aksi halde `installed` uygulama açılana kadar eski kalıyordu.
    func sessionWatchStateDidChange(_ session: WCSession) {
        let isInstalled = session.isWatchAppInstalled
        let reachable = session.isReachable
        print("[WATCH] watchState paired=\(session.isPaired) installed=\(isInstalled)")
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.installed = isInstalled
            self.reachable = reachable
            if isInstalled {
                self.status = "Saat uygulaması kurulu; eşitleme bekleniyor"
                self.flush()
            } else {
                self.status = "Saat uygulaması saate kurulu değil"
            }
        }
    }
    #endif

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard isWatch else { return }
        nonisolated(unsafe) let ctx = applicationContext
        DispatchQueue.main.async { [weak self] in self?.accept(ctx) }
    }

    func sessionReachabilityDidChange(_ session: WCSession) {
        if isWatch {
            WatchDiagnostics.log(session.isReachable ? "telefon erişilebilir" : "telefon erişilemiyor")
        }
        let reachable = session.isReachable
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.reachable = reachable
            // iPhone: saat yeniden erişilebilir olunca son durum hemen gider (W6).
            if !self.isWatch, reachable {
                self.flush()
                self.sendLive()
            }
        }
    }

    /// Yanıt beklemeyen canlı mesaj: iPhone'dan gelen anlık snapshot (W6).
    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        guard isWatch, message["type"] as? String == "snapshot" else { return }
        nonisolated(unsafe) let ctx = message
        DispatchQueue.main.async { [weak self] in
            self?.liveStats.liveReceived += 1
            self?.accept(ctx)
        }
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any],
                 replyHandler: @escaping ([String: Any]) -> Void) {
        nonisolated(unsafe) let replyHandler = replyHandler
        if message["type"] as? String == "refresh" {
            guard !isWatch else {
                replyHandler(["type": "refreshUnavailable"])
                return
            }
            DispatchQueue.main.async { [weak self] in
                self?.refreshHandler?()
                replyHandler(["type": "refreshQueued", "at": Date().timeIntervalSince1970])
            }
            return
        }
        guard message["type"] as? String == "command",
              let data = message["payload"] as? Data,
              let request = try? JSONDecoder().decode(WatchCommandRequest.self, from: data) else {
            replyHandler(["type": "result", "error": "geçersiz istek"])
            return
        }
        guard !isWatch, let handler = commandHandler else {
            let result = WatchCommandResult(id: request.id, status: "unavailable",
                                            message: "Telefon tarafı hazır değil.",
                                            at: Date().timeIntervalSince1970)
            replyHandler(["type": "result", "payload": (try? JSONEncoder().encode(result)) ?? Data()])
            return
        }
        DispatchQueue.main.async {
            handler(request) { result in
                replyHandler(["type": "result", "payload": (try? JSONEncoder().encode(result)) ?? Data()])
            }
        }
    }

    #if os(iOS)
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { session.activate() }
    #endif
}
