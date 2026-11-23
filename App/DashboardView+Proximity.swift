import SwiftUI

extension DashboardView {
    func expireProximityAutoOffIfNeeded() -> Bool {
        guard proximity.enabled, proximity.autoOffEnabled,
              let deadline = proximity.autoOffDeadline,
              ProximityAutoOffPolicy.isExpired(deadline, now: Date()) else { return false }

        ble.recordDiagnostic("Yakınlık süresi doldu; otomasyon pasife alındı, komut gönderilmedi")
        proximity.autoOffDeadline = nil
        proximitySettings.setAutoOffDeadline(nil, vin: vehicle.vin)
        proximity.autoOffTask?.cancel()
        proximity.autoOffTask = nil
        proximity.pendingAutoLockTask?.cancel()
        proximity.pendingAutoLockTask = nil
        proximity.awaitingLockConfirmation = false
        setProximityEnabled(false)
        keepBLEConnected = false
        model.link.stop()
        proximity.autoOffStatus = "Süre doldu; otomasyon kapatıldı. Araca komut gönderilmedi."
        proximity.status = proximity.autoOffStatus
        return true
    }

        func processProximityRSSI(_ rssi: Int) {
        if expireProximityAutoOffIfNeeded() { return }
        guard proximity.enabled, ble.state.isReady, var gate = proximity.gate else { return }
        guard let sampledAt = ble.rssiUpdatedAt,
              ProximityRSSIPolicy.isFresh(sampledAt: sampledAt, now: Date(), profile: proximity.profile) else {
            requireFreshProximityCycle(reason: "GATT RSSI ölçümü eski/geçersiz", resetGuard: false)
            proximity.guard_.noteAmbiguity(now: Date())
            proximity.status = "GATT RSSI ölçümü güncel değil; açma bileti iptal, 30 sn guard."
            ble.recordDiagnostic("gatt_rssi_stale · proximity geçişi ve komut iptal edildi, guard devrede")
            return
        }
        let transition = gate.update(rssi: rssi)
        proximity.gate = gate
        proximity.latencyMeter.noteSample()
        guard let transition else { return }
        ble.recordDiagnostic(transition == .approached
                             ? "Yakınlık eşiği doğrulandı (\(rssi) dBm)"
                             : "Uzaklaşma eşiği doğrulandı (\(rssi) dBm)")

        guard let state = ble.telemetry,
              Date().timeIntervalSince(state.receivedAt) < 15,
              let isLocked = state.isLocked else {
            proximity.status = "Araç kilit durumu güncel değil; otomatik komut gönderilmedi."
            ble.recordDiagnostic("Yakınlık eylemi atlandı: araç kilit telemetrisi güncel değil")
            return
        }
        // Güç durumu: yalnız aksesuar/hazır (3/4) otomasyonu durdurur. Park
        // hâlinde araç 0/1 bildiriyor ve kilit bu durumda uygulanıyor
        // (2026-11-17 kanıtı); eski `powerState == 2` şartı otomasyonu en sık
        // senaryoda sessizce durduruyordu.
        if let reason = ProximityPowerGate.blockReason(powerState: state.powerState) {
            proximity.status = reason
            ble.recordDiagnostic("Yakınlık eylemi atlandı: power=\(state.powerState) (aksesuar/hazır)")
            return
        }

        switch transition {
        case .approached:
            let lastLatency = proximity.latencyMeter.noteApproachDecision(now: Date())
            proximity.lastLatency = lastLatency
            let expected = ProximityLatencyMeter.Reading.expectedInterval(for: proximity.profile)
            ble.recordDiagnostic("proximity_latency · yaklaşma kararı \(lastLatency.cycleLatencyMs.map(String.init) ?? "none") ms · \(lastLatency.samples) örnek · pencere <= \(Int(expected * 1000)) ms")
            if isLocked {
                let decision = proximity.guard_.decideApproach(now: Date())
                switch decision {
                case .sendUnlock:
                    if let recent = AutomaticCommandLedger.shared.recent(action: "unlock",
                                                                        vin: vehicle.vin,
                                                                        within: 30, excluding: .proximity) {
                        proximity.status = "Yakınlık algılandı; \(recent.source == .geofence ? "geofence" : "otomatik") açması yeni gönderildi, çift komut engellendi."
                        ble.recordDiagnostic("proximity_unlock_skipped · son açma \(recent.source.rawValue) kaynaklı; çift komut engellendi")
                    } else if ble.unlock() {
                        proximity.guard_.noteUnlockIssued()
                        AutomaticCommandLedger.shared.note(source: .proximity, action: "unlock", vin: vehicle.vin)
                        pendingAutomaticCommandKind = .unlock
                        pendingAutomaticCommandAt = Date()
                        proximity.lastAutoUnlockAt = Date()
                        recordWidgetCommand("Otomatik kilit açma (yakınlık)")
                        proximity.status = "Yakınlık algılandı; imzalı kilit açma isteği başlatıldı."
                        ble.recordDiagnostic("Yakınlık otomasyonu kilit açma biletiyle istek başlattı")
                        scheduleAutoUnlockReverify()
                    } else {
                        proximity.guard_.noteAmbiguity(now: Date())
                        postProximityCommandNotice(kind: .unlock, failure: .notStarted)
                        proximity.status = "Yakınlık algılandı; kilit açma gönderilmedi: \(ble.lastEvent)"
                        ble.recordDiagnostic("Yakınlık otomasyonu kilit açmayı başlatamadı; bilet iptal, guard devrede")
                    }
                case .deny(let reason):
                    proximity.status = reason
                    ble.recordDiagnostic("Yakınlık açma guard'ı: komut gönderilmedi · \(reason)")
                }
            } else {
                proximity.status = "Yakınlık algılandı; kapılar zaten açık."
            }
        case .departed:
            let now = Date()
            proximity.guard_.noteDepartureConfirmed(now: now)
            proximity.latencyMeter.noteDepartureDecision(now: now)
            guard state.doors.count == 4, state.doors.allSatisfy({ $0 == 0 }) else {
                proximity.status = "Uzaklık algılandı ancak kapılar kapalı doğrulanmadı; kilitleme yapılmadı."
                ble.recordDiagnostic("Yakınlık kilitlemesi atlandı: kapıların tümü kapalı değil/bilinmiyor")
                return
            }
            if !isLocked {
                if !AutoUnlockReverifyPolicy.allowsAutoLock(
                    elapsedSinceAutoUnlock: proximity.lastAutoUnlockAt.map { Date().timeIntervalSince($0) }
                ) {
                    proximity.status = "Açmadan sonra 90 sn içinde uzaklaşma; otomatik kilitleme atlandı."
                    ble.recordDiagnostic("proximity_lock_skipped · auto unlock grace (90 sn)")
                    return
                }
                if let recent = AutomaticCommandLedger.shared.recent(action: "lock", vin: vehicle.vin,
                                                                    within: 60) {
                    let age = Int(Date().timeIntervalSince(recent.at))
                    proximity.status = "Son kilitleme \(age) sn önce denendi; pencere dolana dek tekrar denemiyor."
                    ble.recordDiagnostic("proximity_lock_skipped · son kilitleme \(age) sn önce; 60 sn penceresi")
                    return
                }
                if proximity.autoOffEnabled {
                    proximity.awaitingLockConfirmation = true
                    proximity.pendingAutoLockTask?.cancel()
                    proximity.pendingAutoLockTask = Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 30_000_000_000)
                        guard !Task.isCancelled, proximity.awaitingLockConfirmation else { return }
                        proximity.awaitingLockConfirmation = false
                        proximity.pendingAutoLockTask = nil
                        proximity.autoOffStatus = "Kilit telemetrisi doğrulanmadı; süre sayacı başlatılmadı."
                        ble.recordDiagnostic("Yakınlık kilidi doğrulanmadı; otomatik kapatma sayacı başlamadı")
                    }
                }
                if ble.lock() {
                    AutomaticCommandLedger.shared.note(source: .proximity, action: "lock", vin: vehicle.vin)
                    pendingAutomaticCommandKind = .lock
                    pendingAutomaticCommandAt = Date()
                    recordWidgetCommand("Kilitleme (yakınlık)")
                    proximity.status = "Uzaklaşma algılandı; kilitleme komutu gönderildi; camlar kapatılmaya çalışılıyor."
                    ble.recordDiagnostic("Yakınlık otomasyonu kilitleme komutunu başlattı")
                } else {
                    proximity.pendingAutoLockTask?.cancel()
                    proximity.pendingAutoLockTask = nil
                    proximity.awaitingLockConfirmation = false
                    postProximityCommandNotice(kind: .lock, failure: .notStarted)
                    proximity.status = "Uzaklaşma algılandı; kilitleme başlatılamadı: \(ble.lastEvent)"
                    ble.recordDiagnostic("Yakınlık otomasyonu kilitleme akışını başlatamadı")
                }
            } else {
                proximity.status = "Uzaklaşma algılandı; kapılar zaten kilitli."
            }
        }
    }

    // MARK: - Uzaklaşınca kilitleme bileti

    /// Otomatik açmanın ardından araç kendi kendine kilitlenirse, telefon
    /// hâlâ yakınken **tek** kez yeniden açar. Telemetri/RSSI taze değilse
    /// körlemesine komut gönderilmez.
        func scheduleAutoUnlockReverify() {
        proximity.autoUnlockReverifyTask?.cancel()
        proximity.autoUnlockReverifyTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(AutoUnlockReverifyPolicy.delay * 1_000_000_000))
            guard !Task.isCancelled else { return }
            proximity.autoUnlockReverifyTask = nil
            guard AutoUnlockReverifyPolicy.shouldReverify(
                elapsed: AutoUnlockReverifyPolicy.delay,
                isLocked: ble.telemetry?.isLocked,
                isNear: proximity.gate?.presence == .near,
                attempts: 0
            ) else { return }
            guard ble.state.isReady,
                  let telemetry = ble.telemetry,
                  Date().timeIntervalSince(telemetry.receivedAt) < BLECommandPolicy.telemetryFreshness,
                  let sampledAt = ble.rssiUpdatedAt,
                  Date().timeIntervalSince(sampledAt) <= max(3, proximity.profile.pollInterval * 2) else {
                ble.recordDiagnostic("auto_unlock_reverify_skipped · telemetri/RSSI taze değil")
                return
            }
            guard AutomaticCommandLedger.shared.recent(
                action: "lock", vin: vehicle.vin, within: 60, excluding: .proximity
            ) == nil else {
                ble.recordDiagnostic("auto_unlock_reverify_skipped · kullanıcı/geofence kilidi yeni")
                return
            }
            guard ble.unlock() else {
                ble.recordDiagnostic("auto_unlock_reverify_failed · \(ble.lastEvent)")
                return
            }
            proximity.lastAutoUnlockAt = Date()
            pendingAutomaticCommandKind = .unlock
            pendingAutomaticCommandAt = Date()
            recordWidgetCommand("Otomatik kilit açma (yeniden)")
            ble.recordDiagnostic("auto_unlock_reverify · araç kendi kilitledi; telefon hâlâ yakın, tekrar açıldı")
        }
    }

        func cancelAutoUnlockReverify(clearGrace: Bool = false) {
        proximity.autoUnlockReverifyTask?.cancel()
        proximity.autoUnlockReverifyTask = nil
        if clearGrace { proximity.lastAutoUnlockAt = nil }
    }

        func startCommandCooldown() {
        proximity.commandCooldownTask?.cancel()
        proximity.commandCooldownUntil = Date().addingTimeInterval(10)
        proximity.commandCooldownTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 10_000_000_000)
            guard !Task.isCancelled else { return }
            proximity.commandCooldownUntil = nil
            proximity.commandCooldownTask = nil
        }
    }

        func armDeferredLockTicket() {
        guard ble.state.isReady else {
            showCommands = true
            return
        }
        if ble.telemetry?.isLocked == true {
            proximity.deferredLockStatus = "Araç zaten kilitli; bilet kurulmadı."
            return
        }
        let ticket = DeferredLockTicket()
        proximity.deferredLockTicket = ticket
        deferredLockSettings.setDeadline(ticket.deadline, vin: vehicle.vin)
        proximity.deferredLockStatus = "Bilet kuruldu; sinyal \(BleReconnectPolicy.weakSignalThreshold) dBm altına inince tek kilitleme komutu gönderilecek."
        ble.recordDiagnostic("deferred_lock_armed · uzaklaşınca kilitleme bileti kuruldu")
    }

    /// Diskteki bilet geri yüklenir: uygulama askıya alınsa da kullanıcının
    /// kurduğu bilet sessizce kaybolmaz. Süresi dolmuş kayıt silinir.
        func restoreDeferredLockTicketIfNeeded() {
        guard proximity.deferredLockTicket == nil else { return }
        guard let restored = deferredLockSettings.restoredTicket(vin: vehicle.vin) else { return }
        proximity.deferredLockTicket = restored
        proximity.deferredLockStatus = "Bilet sürüyor; sinyal zayıflayınca tek kilitleme komutu gönderilecek."
        ble.recordDiagnostic("deferred_lock_restored · kayıtlı bilet geri yüklendi")
    }

        func cancelDeferredLockTicket(reason: String) {
        guard proximity.deferredLockTicket != nil else { return }
        proximity.deferredLockTicket = nil
        deferredLockSettings.setDeadline(nil, vin: vehicle.vin)
        proximity.deferredLockStatus = reason
        ble.recordDiagnostic("deferred_lock_cancelled · \(reason)")
    }

    /// Her GATT RSSI örneğinde beslenir. Komut yalnız bilet kurulduysa,
    /// sinyal zayıfsa, telemetri tazeyse ve araç açıksa gider; kayıt tek.
        func processDeferredLockTicket(_ rssi: Int) {
        guard let ticket = proximity.deferredLockTicket else { return }
        if let reason = ProximityPowerGate.blockReason(powerState: ble.telemetry?.powerState) {
            cancelDeferredLockTicket(reason: reason)
            return
        }
        let telemetryAge = ble.telemetry.map { Date().timeIntervalSince($0.receivedAt) }
        let recentLock = AutomaticCommandLedger.shared.recent(
            action: "lock", vin: vehicle.vin, within: 60
        ) != nil
        switch ticket.decide(
            rssi: rssi,
            now: Date(),
            isLocked: ble.telemetry?.isLocked,
            telemetryAge: telemetryAge,
            recentLock: recentLock
        ) {
        case .wait:
            return
        case .cancel(let reason):
            proximity.deferredLockTicket = nil
            deferredLockSettings.setDeadline(nil, vin: vehicle.vin)
            proximity.deferredLockStatus = reason
            ble.recordDiagnostic("deferred_lock_cancelled · \(reason)")
        case .send:
            proximity.deferredLockTicket = nil
            deferredLockSettings.setDeadline(nil, vin: vehicle.vin)
            guard ble.lock() else {
                proximity.deferredLockStatus = "Sinyal zayıfladı ancak kilitleme başlatılamadı: \(ble.lastEvent)"
                ble.recordDiagnostic("deferred_lock_failed · komut başlatılamadı")
                return
            }
            AutomaticCommandLedger.shared.note(
                source: .deferredLock, action: "lock", vin: vehicle.vin
            )
            pendingAutomaticCommandKind = .lock
            pendingAutomaticCommandAt = Date()
            recordWidgetCommand("Kilitleme (uzaklaşma bileti)")
            proximity.deferredLockStatus = "Sinyal zayıfladı (\(rssi) dBm); kilitleme gönderildi, doğrulama bekleniyor."
            ble.recordDiagnostic("deferred_lock_sent · sinyal \(rssi) dBm; tek kilitleme komutu gönderildi")
        }
    }
}
