import SwiftUI
import LocalAuthentication

extension DashboardView {
    // MARK: - Otomatik komut bildirimi

    /// Otomatik (yakınlık) komutun doğrulama sonucu. Yalnız 60 sn içindeki
    /// sonuç bildirime dönüşür; manuel komutlar bu yolu kullanmaz.
    func handleAutomaticCommandOutcome(_ outcome: ProximityCommandNotice.Outcome) {
        guard let kind = vm.pendingAutomaticCommandKind,
              let at = vm.pendingAutomaticCommandAt,
              Date().timeIntervalSince(at) <= 60 else { return }
        vm.pendingAutomaticCommandKind = nil
        vm.pendingAutomaticCommandAt = nil
        if outcome == .verified {
            NotificationPoster.post(ProximityCommandNotice.successDraft(kind: kind, vin: vehicle.vin), using: notificationPoster)
            return
        }
        guard outcome == .failed else { return }
        postProximityCommandNotice(kind: kind, failure: .notVerified)
    }

    /// Başarısız otomatik komut bildirimi. Metin "yeniden gönderilmedi"
    /// der — bildirim komutu tekrar tetiklemez (davranışa sadık).
        func postProximityCommandNotice(kind: ProximityCommandNotice.Kind,
                                            failure: ProximityCommandNotice.Failure) {
        vm.pendingAutomaticCommandKind = nil
        vm.pendingAutomaticCommandAt = nil
        let failureKey = failure == .notVerified ? "notVerified" : "notStarted"
        let throttleKey = StorageKeys.proximityNoticeThrottle(
            vehicle.vin, kind: kind.actionText, failure: failureKey)
        guard noticeThrottle.shouldNotify(key: throttleKey, window: 600) else {
            // Aynı başarısızlık 10 dakikada bir bildirime sığınır; tekrar
            // sessizce kayda geçer (spam engeli; ilk uyarı gecikmez).
            ble.recordDiagnostic("proximity_command_notice · \(kind.actionText) · "
                                 + (failure == .notVerified ? "doğrulanamadı" : "başlatılamadı")
                                 + " · pencere içinde, bildirim susturuldu")
            return
        }
        noticeThrottle.record(key: throttleKey)
        let doorOpen = (ble.telemetry?.openDoorCount ?? 0) > 0 || (ble.telemetry?.trunkAjar ?? 0) != 0
        NotificationPoster.post(
            ProximityCommandNotice.failureDraft(kind: kind, failure: failure, vin: vehicle.vin,
                                                doorOpenContext: doorOpen,
                                                reason: ble.lastCommandReceipt?.failureReason),
            using: notificationPoster
        )
        ble.recordDiagnostic("proximity_command_notice · \(kind.actionText) · "
                             + (failure == .notVerified ? "doğrulanamadı" : "başlatılamadı")
                             + " · bildirim gönderildi")
    }

    /// Eşleşme geçersiz bildirimi: araç başına günde bir kez. Banner ile
    /// aynı `PairingRecovery` metnini kullanır; bildirim komut tetiklemez.
        func notifyPairingRecoveryIfNeeded() {
        let key = StorageKeys.pairingRecoveryNotified(vehicle.vin)
        guard notificationDedupe.shouldNotify(key: key) else { return }
        notificationDedupe.record(key: key)
        NotificationPoster.requestAuthorization(using: notificationPoster)
        NotificationPoster.post(PairingRecovery.notificationDraft(vin: vehicle.vin),
                                using: notificationPoster)
        ble.recordDiagnostic("pairing_lost · kurtarma bildirimi gönderildi (günde bir)")
    }

        func handleBLEState(_ state: BleConnection.State) {
        if ble.needsRepair {
            notifyPairingRecoveryIfNeeded()
        }
        if state.isConnecting || state.isDisconnected || state.isFailed {
            // Araç oturumu ~60 sn'de bir kapanıyor. Her kopmada uzak taban
            // şartı yeniden kurulursa araç yanındayken otomatik açma hiç
            // çalışmaz. Kısa kopmalarda döngü korunur; yalnız 2 dk ve üzeri
            // kopmada (ya da kopma başlangıcı bilinmiyorsa) sıfırlanır.
            if bleSplitStartedAt == nil {
                bleSplitStartedAt = Date()
                // Kopma uzak eşiğinde olduysa uzaklaşma kanıtı sayılır.
                proximity.noteLinkLoss()
            }
            if ProximitySessionSplitPolicy.shouldResetCycle(splitStartedAt: bleSplitStartedAt) {
                requireFreshProximityCycle(reason: "BLE oturumu uzun süre koptu", resetGuard: true)
            }
        }
        if state.isReady {
            vm.hasAuthenticatedBLE = true
            loadCertificateProvenance()
            let longSplit = bleSplitStartedAt.map {
                ProximitySessionSplitPolicy.shouldResetCycle(splitStartedAt: $0)
            } ?? false
            bleSplitStartedAt = nil
            if longSplit {
                requireFreshProximityCycle(reason: "BLE oturumu yeniden kuruldu (uzun kopma)", resetGuard: true)
            }
            if proximity.enabled {
                proximity.status = longSplit
                    ? "Uzun kopmadan sonra bağlandı; önce uzak, sonra yeni yaklaşma kanıtı bekleniyor."
                    : "Bağlı; yakınlık izleniyor (uygulama ekranda kalmalı)."
            }
            return
        }

        // Kopma yaşam döngüsü tek sahipte (BleLinkCoordinator); görünüm
        // yalnız gösterim durumunu günceller.
    }

        func requireFreshProximityCycle(reason: String, resetGuard: Bool) {
        proximity.requireFreshProximityCycle(reason: reason, resetGuard: resetGuard, lockOnBaseline: resetGuard)
    }

        func authenticateBLE(overwriteOwner: Bool = false) async {
        guard !authBusy else { return }
        authBusy = true
        error = nil
        vm.facingError = nil
        defer { authBusy = false }
        do {
            model.link.configure(vin: vehicle.vin, isShared: vehicle.isShared)
            try await model.link.authenticateNow(overwriteOwner: overwriteOwner)
        } catch is CancellationError {
            return
        } catch {
            self.vm.facingError = .from(error)
        }
    }

    func send(_ command: DashboardCommand) {
        switch command {
        case .lock:
            proximity.autoUnlockReverifyTask?.cancel()
            proximity.autoUnlockReverifyTask = nil
            proximity.lastAutoUnlockAt = nil
            ble.nextCommandSource = "pano"
            guard ble.lock() else { return }
            noteManualCommand(action: "lock", label: "Kilitleme")
            startCommandCooldown()
        case .unlock:
            proximity.autoUnlockReverifyTask?.cancel()
            proximity.autoUnlockReverifyTask = nil
            proximity.lastAutoUnlockAt = nil
            ble.nextCommandSource = "pano"
            guard ble.unlock() else { return }
            noteManualCommand(action: "unlock", label: "Kilit açma")
            startCommandCooldown()
        case .trunkOpen:
            guard ble.trunkOpen() else { return }
            recordWidgetCommand("Bagaj açma")
        case .trunkClose:
            guard ble.trunkClose() else { return }
            recordWidgetCommand("Bagaj kapatma")
        case .windowsOpen:
            guard ble.windowsOpen() else { return }
            recordWidgetCommand("Cam açma")
        case .windowsClose:
            guard ble.windowsClose() else { return }
            recordWidgetCommand("Cam kapatma")
        // Oto kilit BLE komutu değildir; approve() uygulama anahtarını çevirir.
        case .automaticLockOn, .automaticLockOff: break
        // Klima bulut (gRPC) komutudur; approve() doğrudan gönderir;
        // BLE/telemetri kapısı uygulanmaz — komut hemen gönderilir.
        case .climateOn:
            Task { await climate.setClimate(on: true) }
            return
        case .climateOff:
            Task { await climate.setClimate(on: false) }
            return
        }
    }

    /// Elle verilen kilit/açma komutu da otomatik komut defterine yazılır:
    /// otomasyonlar 60 sn içinde aynı eylemi tekrar göndermez. Kayıt yalnız
    /// komut kapıdan geçtiyse yazılır — reddedilen komut "gönderildi" sayılmaz.
    func noteManualCommand(action: String, label: String) {
        guard !vehicle.vin.isEmpty else { return }
        AutomaticCommandLedger.shared.note(source: .manual, action: action, vin: vehicle.vin)
        recordWidgetCommand(label)
    }

    /// Widget'a son komut yazımı: yalnız etiket ve zaman; VIN/token asla
    /// yazılmaz. Doğrulama yoksa `verified` nil kalır → "doğrulama yok".
    func recordWidgetCommand(_ label: String, verified: Bool? = nil) {
        VehicleCommandStatusStore.save(
            VehicleCommandStatus(actionLabel: label, sentAt: Date(), verified: verified)
        )
        // Saat ve widget aynı sonucu görür: depo değişikliği tek yayın
        // noktasını tetikler (çağıranların publish etmeyi unutması bitti).
    }

    /// Uygun yakınlık aralığını GATT örneklerinden otomatik algılar.
    /// Öneri bildirimi yalnız kullanıcıya haber verir: kalibrasyon yazımı,
    /// otomasyon açma ve komut **kendiliğinden** olmaz.
    func feedProximityCalibrationSuggestion(_ rssi: Int) {
        guard ble.state.isReady else { return }
        if let calibration = proximityCalibration, calibration.isValid, !proximity.enabled {
            // Geçerli kalibrasyon varken öneri takibi gereksizdir.
            proximity.suggester.reset()
            return
        }
        guard let suggestion = proximity.suggester.feed(rssi) else { return }
        let text = "Uygun aralık algılandı: yakın \(suggestion.nearSample) dBm, uzak \(suggestion.farSample) dBm."
        proximity.status = text + " Onaylamak için yakında/uzakta ölçümleri bu değerlerle kaydedin."
        ble.recordDiagnostic("proximity_autocal · öneri yakın=\(suggestion.nearSample) uzak=\(suggestion.farSample) fark=\(suggestion.separation) dBm")
        postCalibrationSuggestionNotification(suggestion)
    }

    func postCalibrationSuggestionNotification(_ suggestion: ProximityAutoCalibrationSuggester.Suggestion) {
        NotificationPoster.post(
            NotificationPoster.Draft(
                identifier: UUID().uuidString,
                title: "Uygun yakınlık aralığı algılandı",
                body: "Yakın ölçüm \(suggestion.nearSample) dBm, uzak ölçüm \(suggestion.farSample) dBm (fark \(suggestion.separation) dBm). Aralık metreye çevrilmez; otomasyonu kendi kendine açmadım. Onay için yakınlık kartındaki ölçüm düğmelerini kullan."
            ),
            using: notificationPoster
        )
    }

    /// 12 V akü düşükse iPhone'a yerel bildirim. Lastik uyarısıyla aynı
    /// desen: yalnız **taze** telemetri güncellemesinden gelir (önbellekten
    /// gösterilen eski değere yazılmaz), ciddiyet başına günde bir kez,
    /// VIN'siz anahtar ve VIN'siz metin. Eksik veri bildirim üretmez
    /// ("bilgi yok" ≠ uyarı); gerçek 0 kritik bildirimdir.
    /// 12 V akü günlük geçmişi (Android aux_history paritesi); yalnız
    /// taze telemetri kaydı yapılır, eksik gün "—" kalır.

    /// 12 V geçmiş ve bildirim tekniği ortak altyapısı (Core; testli).
        /// Otomatik komut bildirim penceresi: zayıf sinyal döngüsünde aynı
    /// başarısızlık dakikalar içinde tekrar bildirim üretmesin.
        /// Yakınlık/klima kalıcılığı (Core; testli). `enabled` durumu
    /// GaragePreferences'a aittir.
                /// Yerel bildirim gönderimi tek noktadan (Core `NotificationPoster`).
    
    /// Şarj hedefi gözcüsü: yalnız **taze** telemetri + aktif canlı şarj
    /// oturumunda değerlendirilir; hedef aşılınca oturum başına bir kez
    /// bildirim. Anahtar oturum başlangıcını içerir (yeni oturum = yeni
    /// izin). Metin VIN içermez; "araç durdurulmaz" dürüstlüğü korunur.
    func checkChargingTarget(_ parsed: VehicleTelemetry) {
        guard let target = model.chargingTarget,
              model.chargingLive?.charging == true,
              let percent = parsed.batteryPercent,
              ChargingTargetPolicy.reached(target: target, percent: percent) else { return }
        let startedAt = model.chargingLive?.startedAt ?? 0
        let key = "toqdas.chargingtarget.notified.\(vehicle.vin).\(Int(startedAt)).\(target)"
        guard notificationDedupe.shouldNotify(key: key) else { return }
        notificationDedupe.record(key: key)

        NotificationPoster.requestAuthorization(using: notificationPoster)
        NotificationPoster.post(
            NotificationPoster.Draft(
                identifier: UUID().uuidString,
                title: "Şarj hedefi (%\(target)) aşıldı",
                body: "Akü %\(Int(percent.rounded())). Araç şarjı uygulamadan durdurmaz; gerekirse uygulamadan veya şarj ünitesinden durdurabilirsin.",
                timeSensitive: false),
            using: notificationPoster
        )
    }

    func checkAuxiliaryBattery(_ percent: Double?) {
        // Geçmiş kaydı uyarıdan bağımsızdır: sağlıklı değer (> %40) de günün
        // en güncel ölçümü olarak yazılır; eksik/aralık dışı değer record
        // içinde reddedilir. Uyarı değerlendirmesi yalnız bildirimi yönetir.
        vm.auxiliaryHistory = auxiliaryHistoryStore.record(percent: percent, on: Date(), key: auxiliaryHistoryKey)
        notifyAuxiliaryForecastIfNeeded()
        notifyAuxiliaryRapidDropIfNeeded()
        guard let assessment = AuxiliaryBatteryPolicy.assess(percent) else { return }
        let key = StorageKeys.auxiliaryNotified(vehicle.vin, severity: assessment.severity == .critical ? "critical" : "warning")
        guard notificationDedupe.shouldNotify(key: key) else { return }
        notificationDedupe.record(key: key)
        // TOQ-004: hangi değerle hangi bildirimin gittiğini tanı kaydında izlenebilir tut.
        ble.recordDiagnostic("aux_notice · \(assessment.isCritical ? "kritik" : "zayıf") · %\(assessment.percent)")

        NotificationPoster.requestAuthorization(using: notificationPoster)
        // Kritik bandı time-sensitive taşınır: kilitli ekranda ve
        // eşlenmiş saatte yoğun olmayan haptikle görünür (Critical Alerts
        // yetkisi yok; kullanıcının bildirim ayarı geçerlidir).
        NotificationPoster.post(
            NotificationPoster.Draft(
                identifier: UUID().uuidString,
                title: assessment.isCritical ? "12 V akü kritik düşük" : "12 V akü zayıf",
                body: "Akü yüzde \(assessment.percent). "
                    + (assessment.isCritical
                        ? "Uzun parklarda araç açılmayabilir; en kısa sürede şarj/bakım kontrolü önerilir."
                        : "Yakında şarj/bakım kontrolü önerilir."),
                timeSensitive: assessment.isCritical
            ),
            using: notificationPoster
        )
    }

    /// #3 erken uyarı: akü henüz uyarı bandında değilken bu hızla ≤7 günde
    /// kritiğe düşecekse günde bir bildirim. Tahmin olduğu metinde yazılır.
    func notifyAuxiliaryForecastIfNeeded() {
        let trend = auxiliaryTrend
        guard trend.shouldNotifyForecast, let days = trend.daysToCritical else { return }
        let key = "toqdas.aux.forecast.notified.\(vehicle.vin)"
        guard notificationDedupe.shouldNotify(key: key) else { return }
        notificationDedupe.record(key: key)
        NotificationPoster.requestAuthorization(using: notificationPoster)
        NotificationPoster.post(
            NotificationPoster.Draft(
                identifier: "toqdas.aux.forecast",
                title: "12 V akü düşüş eğiliminde",
                body: "Son günlerin eğilimine göre ~\(days) gün içinde kritik seviyeye (%\(AuxiliaryBatteryPolicy.criticalPercent)) inebilir (tahmin). Aracı bir süre hazır modunda tutmak ya da kontrol ettirmek önerilir."),
            using: notificationPoster)
        ble.recordDiagnostic("aux_forecast · ~\(days) gün; bildirim gönderildi")
    }

    /// Hızlı düşüş: mutlak eşik (%40) beklenmeden, 24 saat içinde en az 10 puan
    /// düşüşte gün başına bir bildirim (Core `AuxiliaryBatteryRapidDrop`, testli).
    func notifyAuxiliaryRapidDropIfNeeded() {
        guard let drop = AuxiliaryBatteryRapidDrop.detect(in: storedAuxiliaryHistory) else { return }
        let key = "toqdas.aux.rapiddrop.notified.\(vehicle.vin)"
        guard notificationDedupe.shouldNotify(key: key) else { return }
        notificationDedupe.record(key: key)
        NotificationPoster.requestAuthorization(using: notificationPoster)
        NotificationPoster.post(
            NotificationPoster.Draft(
                identifier: "toqdas.aux.rapiddrop",
                title: "12 V akü hızla düşüyor",
                body: "Son ~\(Int(drop.hours.rounded())) saatte %\(drop.fromPercent)'ten %\(drop.toPercent)'e düştü. Araç uyanık kalıyor olabilir; kontrol etmek önerilir."),
            using: notificationPoster)
        ble.recordDiagnostic("aux_rapid_drop · \(drop.drop) puan / \(Int(drop.hours)) sa; bildirim gönderildi")
    }

    /// #4 "Aracım nerede": yalnız sunucu koordinatı (geocoding yok).
    var vehicleLocation: VehicleLocation? {
        VehicleLocation.make(latitude: vm.telemetry?.latitude,
                             longitude: vm.telemetry?.longitude,
                             updatedAt: vm.telemetry?.vehicleUpdatedAt)
    }

    var auxiliaryHistoryKey: String { StorageKeys.auxiliaryHistory(vehicle.vin) }

    /// Görüntü için geçmiş: taze kayıt varsa state; yoksa kayıtlı veri.
    /// Bilinçli olarak salt-okunurdur (body değerlendirmesinde state
    /// yazımı yapılmaz).
    var storedAuxiliaryHistory: AuxiliaryBatteryHistory {
        if !vm.auxiliaryHistory.samples.isEmpty { return vm.auxiliaryHistory }
        return auxiliaryHistoryStore.load(key: auxiliaryHistoryKey)
    }

    func saveAuxiliaryHistory() {
        auxiliaryHistoryStore.save(vm.auxiliaryHistory, key: auxiliaryHistoryKey)
    }

    /// 12 V trendi: 7 günlük geçmişten yön çıkarımı (Core, testli).
    var auxiliaryTrend: AuxiliaryBatteryTrend {
        AuxiliaryBatteryTrend.make(history: storedAuxiliaryHistory, today: Date())
    }

    func approve(_ command: DashboardCommand) {
        let voiceSourced = voiceSourcedConfirm
        let requiresOwnerAuthentication = voiceSourced && command == .unlock
        voiceSourcedConfirm = false

        // Oto kilit araç komutu değildir: uygulama içi otomasyon anahtarı.
        // Bağlantı/telemetri kapıları uygulanmaz.
        switch command {
        case .automaticLockOn:
            setProximityEnabled(true)
            return
        case .automaticLockOff:
            setProximityEnabled(false)
            return
        case .climateOn:
            // Klima bulut komutu: BLE/telemetri kapısı uygulanmaz.
            Task { await climate.setClimate(on: true) }
            return
        case .climateOff:
            Task { await climate.setClimate(on: false) }
            return
        default:
            break
        }

        guard ble.state.isReady else {
            error = "Araç bağlantısı hazır değil; komut gönderilmedi."
            return
        }

        if voiceSourced {
            guard let state = ble.telemetry,
                  Date().timeIntervalSince(state.receivedAt) < 15 else {
                error = "Araç verisi güncel değil; komut gönderilmedi."
                return
            }
        }

        guard requiresOwnerAuthentication else {
            send(command)
            return
        }

        Task { @MainActor in
            let authenticated = await authenticateVoiceUnlock()
            if authenticated {
                send(command)
            } else {
                error = "Kilit açma için kimlik doğrulaması yapılmadı; komut gönderilmedi."
            }
        }
    }

    func authenticateVoiceUnlock() async -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Vazgeç"
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            return false
        }
        do {
            return try await context.evaluatePolicy(
                .deviceOwnerAuthentication,
                localizedReason: "Sesli komutla kapı kilitlerini açmak için kimliğini doğrula."
            )
        } catch {
            return false
        }
    }

}
