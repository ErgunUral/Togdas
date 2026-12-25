import SwiftUI
import Combine
import LocalAuthentication


/// Yakınlık otomasyonu state ve mantığı.
/// DashboardView'dan çıkarılmıştır (P3-02).
@MainActor
final class ProximityViewModel: ObservableObject {
    // MARK: - Dependencies
    let ble: BleConnection
    let vehicle: Vehicle
    let model: GarageModel
    // Callbacks (DashboardView bağlar)
    var onRecordWidgetCommand: ((String, Bool?) -> Void)?
    var onPostProximityCommandNotice: ((ProximityCommandNotice.Kind, ProximityCommandNotice.Failure) -> Void)?
    /// Arka planda yakınlık algılandığında kullanıcıya doğrulama bildirimi gönderir.
    var onRequestUnlockPrompt: (() -> Void)?
    private var pendingUnlockRequestedAt: Date?
    private var lastUnlockPromptAt: Date?
    var onSetProximityEnabled: ((Bool) -> Bool)?
    var onSetKeepBLEConnected: ((Bool) -> Void)?
    var onShowCommands: (() -> Void)?
    var onStopLink: (() -> Void)?
    var onStartLinkIfNeeded: (() -> Void)?
    var onConfigureLink: (() -> Void)?
    var onAuthenticateBLEIfNeeded: (() -> Void)?
    var onSetPendingAutomaticCommand: ((ProximityCommandNotice.Kind?, Date?) -> Void)?

    // MARK: - State
    @Published var enabled = false
    /// Geçici duraklatma bitiş zamanı (yalnızca bellekte; uygulama açılınca sıfırlanır).
    @Published private(set) var pausedUntil: Date?
    /// Ev bölgesiyle sınırlama: açıkken otomasyon yalnızca evde çalışır.
    @Published var restrictToHome: Bool = UserDefaults.standard.bool(forKey: ProximityLocationPolicy.restrictKey) {
        didSet { UserDefaults.standard.set(restrictToHome, forKey: ProximityLocationPolicy.restrictKey) }
    }
    /// Konum koşulunu sorgular (DashboardView bağlar).
    var locationAllowed: (() -> Bool)?
    /// Son yakınlık olayları (yerel; araç başına saklanır).
    @Published private(set) var eventLog = ProximityEventLog()
    private var eventLogLoadedVIN: String?

    private func loadEventLogIfNeeded() {
        guard eventLogLoadedVIN != vehicle.vin else { return }
        eventLogLoadedVIN = vehicle.vin
        if let data = UserDefaults.standard.data(forKey: Self.eventLogKey(vehicle.vin)),
           let saved = try? JSONDecoder().decode(ProximityEventLog.self, from: data) {
            eventLog = saved
        } else {
            eventLog = ProximityEventLog()
        }
    }

    static func eventLogKey(_ vin: String) -> String { "toqq.proximity.events.\(vin)" }

    /// Olayı kaydeder ve yerel olarak saklar.
    func recordEvent(_ kind: ProximityEvent.Kind, _ detail: String) {
        loadEventLogIfNeeded()
        eventLog.add(kind, detail: detail)
        if let data = try? JSONEncoder().encode(eventLog) {
            UserDefaults.standard.set(data, forKey: Self.eventLogKey(vehicle.vin))
        }
    }

    /// Ekranda gösterilecek son olaylar.
    func recentEvents(_ count: Int) -> [ProximityEvent] {
        loadEventLogIfNeeded()
        return eventLog.recent(count)
    }
    @Published var profile: ProximityProfile = .balanced
    @Published var nearSample: Int?
    @Published var farSample: Int?
    /// Ev bölgesi kalibrasyonu (yalnızca evdeyken kullanılır).
    @Published var homeNearSample: Int?
    @Published var homeFarSample: Int?
    @Published var calibrationSavedAt: Date?
    @Published var gate: ProximityGate?
    @Published var rssiSamples: [Int] = []
    @Published var status = "Ölçüm bekleniyor"
    @Published var guard_ = ProximityCycleGuard()
    @Published var latencyMeter = ProximityLatencyMeter()
    @Published var lastLatency: ProximityLatencyMeter.Reading?
    @Published var suggester = ProximityAutoCalibrationSuggester()
    @Published var showConfirmation = false
    @Published var showGuide = false
    @Published var showScenarioGuide = false
    @Published var scenarioGuideSection: ScenarioSection?
    @Published var autoOffEnabled = false
    @Published var autoOffMinutes = 30
    @Published var autoOffCustomText = "30"
    @Published var autoOffDeadline: Date?
    @Published var autoOffStatus = ""
    @Published var autoOffTask: Task<Void, Never>?
    @Published var pendingAutoLockTask: Task<Void, Never>?
    @Published var awaitingLockConfirmation = false
    @Published var deferredLockTicket: DeferredLockTicket?
    @Published var deferredLockStatus: String?
    @Published var autoUnlockReverifyTask: Task<Void, Never>?
    /// Grace bitince kilitlemeyi yeniden değerlendiren görev (uzaklaşma grace içindeydi).
    var graceLockTask: Task<Void, Never>?
    @Published var lastAutoUnlockAt: Date?
    @Published var commandCooldownUntil: Date?
    @Published var commandCooldownTask: Task<Void, Never>?
    /// Yaklaşma doğrulandı, taze imzalı kilit durumu bekleniyor.
    @Published var pendingApproach: PendingApproach?
    /// Son ham RSSI örneği ve zamanı (kopma anında uzak kanıtı için).
    private var lastSample: (rssi: Int, at: Date)?
    /// Bu döngüde ilk yakın örneğin zamanı (karne: "ilk yakın → açma" süresi).
    private var firstNearAt: Date?
    /// "Önce uzaklaşma görülmedi" karneye döngü başına bir kez yazılır.
    private var ignoredCountedInCycle = false
    private let scorecard = ProximityScorecard()
    /// Son kopma uzak eşiğinde oldu; uzun kopma sıfırlaması bu kanıtı korur.
    /// Bir sonraki yaklaşma kararında tüketilir.
    ///
    /// **Kalıcıdır** (zaman damgası, VIN başına): yalnız bellekte tutulunca
    /// uygulama yeniden başladığında (iOS bellekten attı / güncelleme) kanıt
    /// siliniyor, dönüşte "önce uzaklaşma görülmedi" ile otomatik açma
    /// yapılmıyordu (cihaz kaydı 2026-12-11 18:23). `farEvidenceMaxAge`'den
    /// eski kanıt geçersizdir.
    static let farEvidenceMaxAge: TimeInterval = 12 * 3_600
    private var farEvidenceKey: String { "toqdas.proximity.farEvidenceAt.\(vehicle.vin)" }
    private var farEvidenceFromLinkLoss: Bool {
        get {
            guard let at = UserDefaults.standard.object(forKey: farEvidenceKey) as? Date else { return false }
            let age = Date().timeIntervalSince(at)
            return age >= 0 && age <= Self.farEvidenceMaxAge
        }
        set {
            if newValue {
                UserDefaults.standard.set(Date(), forKey: farEvidenceKey)
            } else {
                UserDefaults.standard.removeObject(forKey: farEvidenceKey)
            }
        }
    }
    /// Tanı satırı sönümlemesi: tür başına 30 sn.
    private var diagnosticThrottle: [String: Date] = [:]
    static let linkLossEvidenceMaxAge: TimeInterval = 30

    // MARK: - Settings
    let proximitySettings = ProximitySettings(store: UserDefaults.standard)
    let climateSettings = ClimateSettings(store: UserDefaults.standard)
    let deferredLockSettings = DeferredLockSettings(store: UserDefaults.standard)
    let cycleGuardStore = ProximityCycleGuardStore(store: UserDefaults.standard)

    // MARK: - Init
    init(ble: BleConnection, vehicle: Vehicle, model: GarageModel) {
        self.ble = ble
        self.vehicle = vehicle
        self.model = model
        if let restored = cycleGuardStore.load(vin: vehicle.vin) {
            self.guard_ = restored
        }
    }

    // MARK: - Computed
    var calibration: ProximityCalibration? {
        guard let near = nearSample, let far = farSample else { return nil }
        return ProximityCalibration(nearSample: near, farSample: far)
    }

    var isCalibrationValid: Bool { calibration?.isValid ?? false }

    var commandsReady: Bool {
        guard ble.state.isReady, let telemetry = ble.telemetry else { return false }
        let age = Date().timeIntervalSince(telemetry.receivedAt)
        guard age >= 0 && age < BLECommandPolicy.telemetryFreshness else { return false }
        if let until = commandCooldownUntil, Date() < until { return false }
        return true
    }

    // MARK: - Auto-off

    @discardableResult
    func expireProximityAutoOffIfNeeded() -> Bool {
        guard enabled, autoOffEnabled,
              let deadline = autoOffDeadline,
              ProximityAutoOffPolicy.isExpired(deadline, now: Date()) else { return false }

        ble.recordDiagnostic("Yakınlık süresi doldu; otomasyon pasife alındı, komut gönderilmedi")
        autoOffDeadline = nil
        proximitySettings.setAutoOffDeadline(nil, vin: vehicle.vin)
        autoOffTask?.cancel(); autoOffTask = nil
        pendingAutoLockTask?.cancel(); pendingAutoLockTask = nil
        awaitingLockConfirmation = false
        _ = onSetProximityEnabled?(false)
        onSetKeepBLEConnected?(false)
        onStopLink?()
        autoOffStatus = "Süre doldu; otomasyon kapatıldı. Araca komut gönderilmedi."
        status = autoOffStatus
        return true
    }

    // MARK: - RSSI processing

    var isPaused: Bool { ProximityPause.isPaused(until: pausedUntil, now: Date()) }

    /// Yakınlık otomasyonunu verilen süre kadar duraklatır (kilit açma ve kapama dahil).
    func pause(for seconds: TimeInterval) {
        pausedUntil = Date().addingTimeInterval(seconds)
        recordEvent(.paused, "\(Int(seconds / 3600)) saat duraklatıldı")
        cancelAutoUnlockReverify(clearGrace: true)
        pendingApproach = nil
        status = "Duraklatıldı; yakınlık otomasyonu geçici olarak kapalı."
    }

    func resumePause() {
        pausedUntil = nil
        status = "Duraklatma kaldırıldı."
    }

    func processProximityRSSI(_ rssi: Int) {
        if expireProximityAutoOffIfNeeded() { return }
        guard !isPaused else { return }
        guard enabled, ble.state.isReady, var gate = gate else { return }
        lastSample = (rssi, Date())
        guard let sampledAt = ble.rssiUpdatedAt,
              ProximityRSSIPolicy.isFresh(sampledAt: sampledAt, now: Date(), profile: profile) else {
            requireFreshProximityCycle(reason: "GATT RSSI ölçümü eski/geçersiz", resetGuard: false)
            guard_.noteAmbiguity(now: Date())
            cycleGuardStore.save(guard_, vin: vehicle.vin)
            status = "GATT RSSI ölçümü güncel değil; açma bileti iptal, 30 sn guard."
            ble.recordDiagnostic("gatt_rssi_stale · proximity geçişi ve komut iptal edildi, guard devrede")
            return
        }
        let wasAwaitingFarBaseline = gate.isAwaitingFarBaseline
        let transition = gate.update(rssi: rssi)
        self.gate = gate
        latencyMeter.noteSample()
        if gate.isNearSample(rssi) {
            if firstNearAt == nil { firstNearAt = Date() }
        } else if gate.isFarSample(rssi) {
            firstNearAt = nil
            ignoredCountedInCycle = false
        }
        // Oturum yenilendikten sonra istenen "uzak taban" doğrulandığında gate
        // bilinçli olarak `departed` geçişi üretmez (kilitleme akışı tekrar
        // çalışmasın). Ancak bu uzaklaşma, açma guard'ı için geçerli bir
        // "uzaklaşma kanıtı"dır; sayılmazsa sonraki yaklaşma sürekli
        // "Yeni uzak-geri yaklaşma kanıtı gerekli" ile reddediliyordu.
        if wasAwaitingFarBaseline, !gate.isAwaitingFarBaseline, gate.presence == .far {
            guard_.noteDepartureConfirmed(now: Date())
            cycleGuardStore.save(guard_, vin: vehicle.vin)
            ble.recordDiagnostic("proximity_far_baseline · uzak taban doğrulandı; yeni yaklaşma açmaya uygun")
        }
        if gate.isAwaitingFarBaseline, gate.isNearSample(rssi) {
            // Eskiden sessizdi: araç yanında READY olunca açma hiç denenmez.
            status = "Yakındasınız ama bu oturumda önce uzaklaşma görülmedi; otomatik açma beklemede."
            recordThrottledDiagnostic("near_ignored_baseline",
                                      "proximity_near_ignored · uzak taban bekleniyor (\(rssi) dBm)")
            if !ignoredCountedInCycle {
                ignoredCountedInCycle = true
                scorecard.note(.waitingFarBaseline)
            }
        }
        guard let transition else {
            evaluatePendingApproach()
            return
        }
        ble.recordDiagnostic(transition == .approached
                             ? "Yakınlık eşiği doğrulandı (\(rssi) dBm)"
                             : "Uzaklaşma eşiği doğrulandı (\(rssi) dBm)")

        if transition == .departed, pendingApproach != nil {
            pendingApproach = nil
            ble.recordDiagnostic("proximity_approach_expired · uzaklaşma; bekleyen açma iptal")
        }

        guard let state = ble.telemetry,
              Date().timeIntervalSince(state.receivedAt) < PendingApproach.telemetryFreshness,
              let isLocked = state.isLocked else {
            if transition == .approached {
                // Yaklaşma tüketilmez: taze imzalı durum gelene kadar beklenir.
                pendingApproach = PendingApproach(startedAt: Date())
                let age = ble.telemetry.map { "\(Int(Date().timeIntervalSince($0.receivedAt))) sn" } ?? "yok"
                status = "Yakınlık algılandı; araçtan güncel kilit durumu bekleniyor (en çok 90 sn)."
                ble.recordDiagnostic("proximity_approach_pending · telemetri bekleniyor (yaş \(age))")
                return
            }
            status = "Araç kilit durumu güncel değil; otomatik komut gönderilmedi."
            ble.recordDiagnostic("Yakınlık eylemi atlandı: araç kilit telemetrisi güncel değil")
            scorecard.note(.staleTelemetry)
            return
        }
        if transition == .approached { pendingApproach = nil }
        if let reason = ProximityPowerGate.blockReason(powerState: state.powerState) {
            status = reason
            ble.recordDiagnostic("Yakınlık eylemi atlandı: power=\(state.powerState) (aksesuar/hazır)")
            if transition == .approached { scorecard.note(.powerBlocked) }
            return
        }

        switch transition {
        case .approached:
            handleApproach(isLocked: isLocked)
        case .departed:
            handleDeparture(isLocked: isLocked, doors: state.doors, trunkAjar: state.trunkAjar)
        }
    }

    private func handleApproach(isLocked: Bool) {
        // Kullanıcı geri döndü: bekleyen grace kilitlemesi artık gereksiz.
        graceLockTask?.cancel(); graceLockTask = nil
        guard locationAllowed?() ?? true else {
            recordEvent(.denied, "ev bölgesi dışında; konum koşulu nedeniyle karar verilmedi")
            status = "Ev bölgesi dışındasın; yakınlık otomasyonu bu konumda çalışmaz."
            return
        }
        recordEvent(.approach, isLocked ? "kapılar kilitli" : "kapılar açık")
        farEvidenceFromLinkLoss = false
        let lastLatency = latencyMeter.noteApproachDecision(now: Date())
        self.lastLatency = lastLatency
        let expected = ProximityLatencyMeter.Reading.expectedInterval(for: profile)
        ble.recordDiagnostic("proximity_latency · yaklaşma kararı \(lastLatency.cycleLatencyMs.map(String.init) ?? "none") ms · \(lastLatency.samples) örnek · pencere <= \(Int(expected * 1000)) ms")
        let nearToDecisionMs = firstNearAt.map { ProximityLatencyMeter.latencyMs(from: $0, to: Date()) }
        if lastLatency.cycleLatencyMs == nil, let ms = nearToDecisionMs {
            ble.recordDiagnostic("proximity_latency · ilk yakın örnekten karara \(ms) ms")
        }
        guard isLocked else {
            status = "Yakınlık algılandı; kapılar zaten açık."
            scorecard.note(.alreadyOpen)
            return
        }
        let decision = guard_.decideApproach(now: Date())
        switch decision {
        case .sendUnlock:
            ble.nextCommandSource = "yakınlık"
            if let recent = AutomaticCommandLedger.shared.recent(action: "unlock",
                                                                vin: vehicle.vin,
                                                                within: 30, excluding: .proximity) {
                status = "Yakınlık algılandı; \(recent.source == .geofence ? "geofence" : "otomatik") açması yeni gönderildi, çift komut engellendi."
                ble.recordDiagnostic("proximity_unlock_skipped · son açma \(recent.source.rawValue) kaynaklı; çift komut engellendi")
                ble.nextCommandSource = nil
                scorecard.note(.duplicate)
            } else if !ProximityUnlockGate.canPromptForAuth(appActive: UIApplication.shared.applicationState == .active) {
                // Arka planda kimlik doğrulama penceresi açılamaz; kapı açılmaz. Kullanıcıya
                // bildirim gönderilir; uygulama öne gelince bekleyen istek 60 sn içinde işlenir.
                ble.nextCommandSource = nil
                guard_.noteAmbiguity(now: Date())
                cycleGuardStore.save(guard_, vin: vehicle.vin)
                scorecard.note(.notStarted)
                recordEvent(.unlockGated, "uygulama arka planda; doğrulama bekleniyor")
                status = "Yakınlık algılandı; kapıyı açmak için uygulamayı açıp doğrulayın."
                pendingUnlockRequestedAt = Date()
                if ProximityUnlockPrompt.shouldPrompt(lastPromptAt: lastUnlockPromptAt, now: Date()) {
                    lastUnlockPromptAt = Date()
                    onRequestUnlockPrompt?()
                }
                ble.recordDiagnostic("proximity_unlock_gated · uygulama arka planda; kimlik doğrulaması yapılamaz")
            } else {
                // Her yakınlık açmasında Face ID / cihaz doğrulaması istenir; sinyal tek başına yetmez.
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    guard await Self.authenticateProximityUnlock() else {
                        self.recordEvent(.unlockFailed, "doğrulama iptal edildi veya başarısız")
                        self.ble.nextCommandSource = nil
                        self.guard_.noteAmbiguity(now: Date())
                        self.cycleGuardStore.save(self.guard_, vin: self.vehicle.vin)
                        self.scorecard.note(.notStarted)
                        self.status = "Kimlik doğrulanmadı; kapı açılmadı."
                        self.ble.recordDiagnostic("proximity_unlock_gated · doğrulama başarısız veya iptal")
                        return
                    }
                    self.performAutoUnlock(nearToDecisionMs: nearToDecisionMs)
                }
            }
        case .deny(let reason):
            recordEvent(.denied, reason)
            status = reason
            ble.nextCommandSource = nil
            scorecard.note(.denied)
            ble.recordDiagnostic("Yakınlık açma guard'ı: komut gönderilmedi · \(reason)")
        }
    }

    /// Grace süresi bitince kilit durumunu taze telemetriden yeniden okur.
    /// Araç bu sürede kendi kilitlediyse hiçbir komut gönderilmez.
    private func scheduleGraceLockRecheck(after seconds: TimeInterval) {
        graceLockTask?.cancel()
        graceLockTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(max(0, seconds) * 1_000_000_000))
            guard let self, !Task.isCancelled else { return }
            self.graceLockTask = nil
            self.runGraceLockRecheck()
        }
    }

    private func runGraceLockRecheck() {
        guard let state = ble.telemetry,
              Date().timeIntervalSince(state.receivedAt) < PendingApproach.telemetryFreshness,
              let isLocked = state.isLocked else {
            status = "Kilit yeniden denenemedi: araçtan taze durum gelmedi."
            ble.recordDiagnostic("proximity_grace_recheck · taze telemetri yok; kilitleme gönderilmedi")
            return
        }
        if isLocked {
            status = "Araç kendi kendine kilitlendi."
            ble.recordDiagnostic("proximity_grace_recheck · araç zaten kilitli")
            return
        }
        ble.recordDiagnostic("proximity_grace_recheck · araç hâlâ açık; kilitleme yeniden değerlendiriliyor")
        handleDeparture(isLocked: false, doors: state.doors, trunkAjar: state.trunkAjar)
    }

    private func handleDeparture(isLocked: Bool, doors: [Int], trunkAjar: Int) {
        guard locationAllowed?() ?? true else {
            recordEvent(.denied, "ev bölgesi dışında; uzaklaşma için kilitleme yapılmadı")
            return
        }
        let now = Date()
        guard_.noteDepartureConfirmed(now: now)
        cycleGuardStore.save(guard_, vin: vehicle.vin)
        latencyMeter.noteDepartureDecision(now: now)
        guard doors.count == 4, doors.allSatisfy({ $0 == 0 }) else {
            status = "Uzaklık algılandı ancak kapılar kapalı doğrulanmadı; kilitleme yapılmadı."
            ble.recordDiagnostic("Yakınlık kilitlemesi atlandı: kapıların tümü kapalı değil/bilinmiyor")
            return
        }
        if !isLocked {
            let sinceAutoUnlock = lastAutoUnlockAt.map { Date().timeIntervalSince($0) }
            if !AutoUnlockReverifyPolicy.allowsAutoLock(elapsedSinceAutoUnlock: sinceAutoUnlock) {
                // Atlamak yerine grace bitince yeniden değerlendir: araç kendi kendine
                // kilitlemediyse kullanıcı hâlâ uzaktaysa kilitleme gönderilir.
                let wait = AutoUnlockReverifyPolicy.remainingGrace(elapsedSinceAutoUnlock: sinceAutoUnlock)
                scheduleGraceLockRecheck(after: wait)
                status = "Açmadan sonra 90 sn içinde uzaklaşma; \(Int(wait.rounded())) sn sonra kilit yeniden denenecek."
                ble.recordDiagnostic("proximity_lock_deferred · auto unlock grace; \(Int(wait.rounded())) sn sonra yeniden denenecek")
                return
            }
            if let recent = AutomaticCommandLedger.shared.recent(action: "lock", vin: vehicle.vin, within: 60) {
                let age = Int(Date().timeIntervalSince(recent.at))
                status = "Son kilitleme \(age) sn önce denendi; pencere dolana dek tekrar denemiyor."
                ble.recordDiagnostic("proximity_lock_skipped · son kilitleme \(age) sn önce; 60 sn penceresi")
                return
            }
            if autoOffEnabled {
                awaitingLockConfirmation = true
                pendingAutoLockTask?.cancel()
                pendingAutoLockTask = Task { @MainActor [weak self] in
                    try? await Task.sleep(nanoseconds: 30_000_000_000)
                    guard let self, !Task.isCancelled, self.awaitingLockConfirmation else { return }
                    self.awaitingLockConfirmation = false
                    self.pendingAutoLockTask = nil
                    self.autoOffStatus = "Kilit telemetrisi doğrulanmadı; süre sayacı başlatılmadı."
                    self.ble.recordDiagnostic("Yakınlık kilidi doğrulanmadı; otomatik kapatma sayacı başlamadı")
                }
            }
            ble.nextCommandSource = "yakınlık"
            if ble.lock() {
                recordEvent(.lockSent, "uzaklaşma sonrası kilitleme")
                AutomaticCommandLedger.shared.note(source: .proximity, action: "lock", vin: vehicle.vin)
                onSetPendingAutomaticCommand?(.lock, Date())
                onRecordWidgetCommand?("Kilitleme (yakınlık)", nil)
                status = "Uzaklaşma algılandı; kilitleme komutu gönderildi; camlar kapatılmaya çalışılıyor."
                ble.recordDiagnostic("Yakınlık otomasyonu kilitleme komutunu başlattı")
            } else {
                // Kilit komutu başlatılamasa bile uzaklaşma güvenlik davranışı
                // camları açık bırakmamalı; cam dizisi kilitten bağımsız best-effort
                // olarak denenir.
                ble.closeWindowsOnDeparture()
                recordEvent(.lockFailed, "kilitleme komutu başlatılamadı")
                pendingAutoLockTask?.cancel(); pendingAutoLockTask = nil
                awaitingLockConfirmation = false
                onPostProximityCommandNotice?(.lock, .notStarted)
                status = "Uzaklaşma algılandı; kilitleme başlatılamadı, cam kapatma deneniyor: \(ble.lastEvent)"
                ble.recordDiagnostic("Yakınlık otomasyonu kilitleme akışını başlatamadı; cam kapatma dizisi ayrıca başlatıldı")
            }
        } else {
            status = "Uzaklaşma algılandı; kapılar zaten kilitli. Camlar kapatılıyor."
            ble.recordDiagnostic("proximity_departure · araç zaten kilitli; cam kapatma darbe dizisi gönderiliyor")
            ble.closeWindowsOnDeparture()
        }
    }

    // MARK: - Pending approach

    /// Bekleyen yaklaşmayı yeniden değerlendirir. RSSI örneğinde ve yeni
    /// imzalı telemetri geldiğinde çağrılır; en fazla bir açma kararı verir.
    func evaluatePendingApproach() {
        guard let pending = pendingApproach else { return }
        guard enabled else { pendingApproach = nil; return }
        let now = Date()
        let telemetry = ble.telemetry
        let decision = pending.decide(
            now: now,
            isNear: gate?.presence == .near,
            telemetryAge: ble.state.isReady ? telemetry.map { now.timeIntervalSince($0.receivedAt) } : nil,
            isLocked: telemetry?.isLocked
        )
        switch decision {
        case .wait:
            return
        case .cancel(let reason):
            pendingApproach = nil
            status = reason
            ble.recordDiagnostic("proximity_approach_expired · \(reason)")
        case .proceed(let isLocked):
            pendingApproach = nil
            ble.recordDiagnostic("proximity_approach_resumed · \(Int(pending.elapsed(now: now))) sn sonra taze kilit durumu geldi")
            if let reason = ProximityPowerGate.blockReason(powerState: telemetry?.powerState) {
                status = reason
                ble.recordDiagnostic("Yakınlık eylemi atlandı: power=\(telemetry?.powerState ?? -1) (aksesuar/hazır)")
                return
            }
            handleApproach(isLocked: isLocked)
        }
    }

    /// BLE bağlantısı koptuğunda çağrılır. Son taze RSSI uzak eşiğindeyse
    /// bu bir uzaklaşma kanıtıdır; dönüşte yeni uzak taban beklenmeden
    /// yaklaşma açmaya uygun olur. Güçlü sinyalde (aracın olağan oturum
    /// kapatması) kanıt sayılmaz — tek bilet kuralı korunur.
    func noteLinkLoss(now: Date = Date()) {
        if pendingApproach != nil {
            pendingApproach = nil
            ble.recordDiagnostic("proximity_approach_expired · bağlantı koptu; bekleyen açma iptal")
        }
        guard enabled, var gate = gate,
              let sample = lastSample,
              now.timeIntervalSince(sample.at) <= Self.linkLossEvidenceMaxAge,
              gate.isFarSample(sample.rssi) else {
            farEvidenceFromLinkLoss = false
            return
        }
        gate.acceptFarBaselineFromLinkLoss()
        self.gate = gate
        guard_.noteDepartureConfirmed(now: now)
        cycleGuardStore.save(guard_, vin: vehicle.vin)
        lastSample = nil
        farEvidenceFromLinkLoss = true
        ble.recordDiagnostic("proximity_far_by_link_loss · bağlantı \(sample.rssi) dBm'de koptu; uzaklaşma kanıtı sayıldı")
    }

    private func recordThrottledDiagnostic(_ kind: String, _ message: String) {
        let now = Date()
        if let last = diagnosticThrottle[kind], now.timeIntervalSince(last) < 30 { return }
        diagnosticThrottle[kind] = now
        ble.recordDiagnostic(message)
    }

    // MARK: - Reverify / cooldown

    /// Uygulama öne geldiğinde, arka planda bekleyen açma isteği varsa (60 sn içinde)
    /// doğrulama ister ve kapıyı açar. Süre dolmuşsa istek düşer.
    func resumePendingUnlockIfNeeded() {
        let requestedAt = pendingUnlockRequestedAt
        pendingUnlockRequestedAt = nil
        guard ProximityUnlockGate.canResumePending(requestedAt: requestedAt,
                                                   appActive: UIApplication.shared.applicationState == .active,
                                                   now: Date()) else { return }
        guard ble.telemetry?.isLocked != false else {
            status = "Kapılar zaten açık."
            return
        }
        Task { @MainActor [weak self] in
            guard let self else { return }
            guard await Self.authenticateProximityUnlock() else {
                self.status = "Kimlik doğrulanmadı; kapı açılmadı."
                return
            }
            self.performAutoUnlock(nearToDecisionMs: nil)
        }
    }

    /// Yakınlıkla kilit açma (doğrulama başarılı olduktan sonra çağrılır).
    private func performAutoUnlock(nearToDecisionMs: Int?) {
        if ble.unlock() {
        recordEvent(.unlockSent, "doğrulama sonrası kilit açma")
        scorecard.note(.unlockSent, latencyMs: nearToDecisionMs)
            guard_.noteUnlockIssued()
            cycleGuardStore.save(guard_, vin: vehicle.vin)
            AutomaticCommandLedger.shared.note(source: .proximity, action: "unlock", vin: vehicle.vin)
            onSetPendingAutomaticCommand?(.unlock, Date())
            lastAutoUnlockAt = Date()
            onRecordWidgetCommand?("Otomatik kilit açma (yakınlık)", nil)
            status = "Yakınlık algılandı; imzalı kilit açma isteği başlatıldı."
            ble.recordDiagnostic("Yakınlık otomasyonu kilit açma biletiyle istek başlattı")
            scheduleAutoUnlockReverify()
            } else {
            recordEvent(.unlockFailed, "kilit açma komutu başlatılamadı")
        scorecard.note(.notStarted)
            status = "Yakınlık algılandı; kilit açma gönderilmedi: \(ble.lastEvent)"
            ble.recordDiagnostic("Yakınlık otomasyonu kilit açmayı başlatamadı; bilet iptal, guard devrede")
            }
    }

    /// Face ID ya da cihaz parolası ile kullanıcı doğrulaması. Yakınlık tek başına yetmez.
    static func authenticateProximityUnlock() async -> Bool {
        await OwnerAuthentication.authenticate(reason: "Yakınlıkla kapı kilidini açmak için kimliğini doğrula.")
    }

    func scheduleAutoUnlockReverify() {
        autoUnlockReverifyTask?.cancel()
        autoUnlockReverifyTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(AutoUnlockReverifyPolicy.delay * 1_000_000_000))
            guard let self, !Task.isCancelled else { return }
            self.autoUnlockReverifyTask = nil
            guard AutoUnlockReverifyPolicy.shouldReverify(
                elapsed: AutoUnlockReverifyPolicy.delay,
                isLocked: self.ble.telemetry?.isLocked,
                isNear: self.gate?.presence == .near,
                attempts: 0
            ) else { return }
            guard self.ble.state.isReady,
                  let telemetry = self.ble.telemetry,
                  Date().timeIntervalSince(telemetry.receivedAt) < BLECommandPolicy.telemetryFreshness,
                  let sampledAt = self.ble.rssiUpdatedAt,
                  Date().timeIntervalSince(sampledAt) <= max(3, self.profile.pollInterval * 2) else {
                self.ble.recordDiagnostic("auto_unlock_reverify_skipped · telemetri/RSSI taze değil")
                return
            }
            guard AutomaticCommandLedger.shared.recent(
                action: "lock", vin: self.vehicle.vin, within: 60, excluding: .proximity
            ) == nil else {
                self.ble.recordDiagnostic("auto_unlock_reverify_skipped · kullanıcı/geofence kilidi yeni")
                return
            }
            // Araç kendi kendine kilitlediyse yalnız RSSI'a güvenilmez: ilk
            // yakınlık açması gibi sahip doğrulaması (Face ID / parola) istenir.
            guard await Self.authenticateProximityUnlock() else {
                self.ble.recordDiagnostic("auto_unlock_reverify_skipped · kimlik doğrulanmadı")
                return
            }
            self.ble.nextCommandSource = "yakınlık"
            guard self.ble.unlock() else {
                self.ble.recordDiagnostic("auto_unlock_reverify_failed · \(self.ble.lastEvent)")
                return
            }
            self.lastAutoUnlockAt = Date()
            self.onSetPendingAutomaticCommand?(.unlock, Date())
            self.onRecordWidgetCommand?("Otomatik kilit açma (yeniden)", nil)
            self.ble.recordDiagnostic("auto_unlock_reverify · araç kendi kilitledi; telefon hâlâ yakın, tekrar açıldı")
        }
    }

    func cancelAutoUnlockReverify(clearGrace: Bool = false) {
        autoUnlockReverifyTask?.cancel()
        autoUnlockReverifyTask = nil
        if clearGrace { lastAutoUnlockAt = nil }
    }

    func startCommandCooldown() {
        commandCooldownTask?.cancel()
        commandCooldownUntil = Date().addingTimeInterval(10)
        commandCooldownTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 10_000_000_000)
            guard let self, !Task.isCancelled else { return }
            self.commandCooldownUntil = nil
            self.commandCooldownTask = nil
        }
    }

    /// Guard'ı sıfırla ve store'u temizle.
    func resetCycleGuard() {
        guard_ = ProximityCycleGuard()
        cycleGuardStore.clear(vin: vehicle.vin)
    }

    // MARK: - Fresh cycle

    func requireFreshProximityCycle(reason: String, resetGuard: Bool, lockOnBaseline: Bool = false) {
        guard enabled, var gate = gate,
              !gate.isAwaitingFarBaseline,
              gate.presence != .unknown || !rssiSamples.isEmpty else { return }
        gate.requireFreshCycle(departureOnBaseline: lockOnBaseline)
        self.gate = gate
        pendingApproach = nil
        cancelAutoUnlockReverify(clearGrace: true)
        if resetGuard {
            guard_ = ProximityCycleGuard()
            cycleGuardStore.clear(vin: vehicle.vin)
            latencyMeter = ProximityLatencyMeter()
            suggester = ProximityAutoCalibrationSuggester()
        } else {
            latencyMeter.noteBaseline(now: Date())
        }
        rssiSamples.removeAll()
        if farEvidenceFromLinkLoss, var restored = self.gate {
            restored.acceptFarBaselineFromLinkLoss()
            self.gate = restored
            guard_.noteDepartureConfirmed(now: Date())
            cycleGuardStore.save(guard_, vin: vehicle.vin)
            status = "BLE oturumu yenilendi; bağlantı uzakta koptuğu için yeni yaklaşma açmaya uygun."
            ble.recordDiagnostic("proximity_fresh_cycle · \(reason) · kopma uzakta oldu, uzak taban korundu")
            return
        }
        status = "BLE oturumu yenilendi; önce uzak, sonra yeni yaklaşma kanıtı bekleniyor."
        ble.recordDiagnostic("proximity_fresh_cycle · \(reason)")
    }

    // MARK: - Deferred lock ticket

    func armDeferredLockTicket() {
        guard ble.state.isReady else {
            onShowCommands?()
            return
        }
        if ble.telemetry?.isLocked == true {
            deferredLockStatus = "Araç zaten kilitli; bilet kurulmadı."
            return
        }
        let ticket = DeferredLockTicket()
        deferredLockTicket = ticket
        deferredLockSettings.setDeadline(ticket.deadline, vin: vehicle.vin)
        deferredLockStatus = "Bilet kuruldu; sinyal \(BleReconnectPolicy.weakSignalThreshold) dBm altına inince tek kilitleme komutu gönderilecek."
        ble.recordDiagnostic("deferred_lock_armed · uzaklaşınca kilitleme bileti kuruldu")
    }

    func restoreDeferredLockTicketIfNeeded() {
        guard deferredLockTicket == nil else { return }
        guard let restored = deferredLockSettings.restoredTicket(vin: vehicle.vin) else { return }
        deferredLockTicket = restored
        deferredLockStatus = "Bilet sürüyor; sinyal zayıflayınca tek kilitleme komutu gönderilecek."
        ble.recordDiagnostic("deferred_lock_restored · kayıtlı bilet geri yüklendi")
    }

    func cancelDeferredLockTicket(reason: String) {
        guard deferredLockTicket != nil else { return }
        deferredLockTicket = nil
        deferredLockSettings.setDeadline(nil, vin: vehicle.vin)
        deferredLockStatus = reason
        ble.recordDiagnostic("deferred_lock_cancelled · \(reason)")
    }

    func processDeferredLockTicket(_ rssi: Int) {
        guard let ticket = deferredLockTicket else { return }
        if let reason = ProximityPowerGate.blockReason(powerState: ble.telemetry?.powerState) {
            cancelDeferredLockTicket(reason: reason)
            return
        }
        let telemetryAge = ble.telemetry.map { Date().timeIntervalSince($0.receivedAt) }
        let recentLock = AutomaticCommandLedger.shared.recent(action: "lock", vin: vehicle.vin, within: 60) != nil
        switch ticket.decide(rssi: rssi, now: Date(), isLocked: ble.telemetry?.isLocked,
                             telemetryAge: telemetryAge, recentLock: recentLock) {
        case .wait:
            return
        case .cancel(let reason):
            deferredLockTicket = nil
            deferredLockSettings.setDeadline(nil, vin: vehicle.vin)
            deferredLockStatus = reason
            ble.recordDiagnostic("deferred_lock_cancelled · \(reason)")
        case .send:
            deferredLockTicket = nil
            deferredLockSettings.setDeadline(nil, vin: vehicle.vin)
            ble.nextCommandSource = "yakınlık-bilet"
            guard ble.lock() else {
                deferredLockStatus = "Sinyal zayıfladı ancak kilitleme başlatılamadı: \(ble.lastEvent)"
                ble.recordDiagnostic("deferred_lock_failed · komut başlatılamadı")
                return
            }
            AutomaticCommandLedger.shared.note(source: .deferredLock, action: "lock", vin: vehicle.vin)
            onSetPendingAutomaticCommand?(.lock, Date())
            onRecordWidgetCommand?("Kilitleme (uzaklaşma bileti)", nil)
            deferredLockStatus = "Sinyal zayıfladı (\(rssi) dBm); kilitleme gönderildi, doğrulama bekleniyor."
            ble.recordDiagnostic("deferred_lock_sent · sinyal \(rssi) dBm; tek kilitleme komutu gönderildi")
        }
    }
}
