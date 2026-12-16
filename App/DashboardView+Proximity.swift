import SwiftUI

extension DashboardView {
    @discardableResult
    func expireProximityAutoOffIfNeeded() -> Bool { wireProximityCallbacks(); return proximity.expireProximityAutoOffIfNeeded() }

    func processProximityRSSI(_ rssi: Int) { wireProximityCallbacks(); proximity.processProximityRSSI(rssi) }

    func scheduleAutoUnlockReverify() { wireProximityCallbacks(); proximity.scheduleAutoUnlockReverify() }

    func cancelAutoUnlockReverify(clearGrace: Bool = false) { wireProximityCallbacks(); proximity.cancelAutoUnlockReverify(clearGrace: clearGrace) }

    func startCommandCooldown() { wireProximityCallbacks(); proximity.startCommandCooldown() }

    func armDeferredLockTicket() { wireProximityCallbacks(); proximity.armDeferredLockTicket() }

    func restoreDeferredLockTicketIfNeeded() { wireProximityCallbacks(); proximity.restoreDeferredLockTicketIfNeeded() }

    func cancelDeferredLockTicket(reason: String) { wireProximityCallbacks(); proximity.cancelDeferredLockTicket(reason: reason) }

    func processDeferredLockTicket(_ rssi: Int) { wireProximityCallbacks(); proximity.processDeferredLockTicket(rssi) }
}



extension DashboardView {
    /// Konum (ev içi/dışı) değişince, yakınlık etkinse eşikleri o konumun kalibrasyonuyla yeniden kurar.
    func refreshProximityGateForPlace() {
        guard proximity.enabled, let calibration = proximityCalibration, calibration.isValid else { return }
        proximity.gate = ProximityGate(calibration: calibration, profile: proximity.profile)
    }

    func wireProximityCallbacks() {
        let p = proximity
        p.onRecordWidgetCommand = { [weak p] label, verified in
            guard p != nil else { return }
            VehicleCommandStatusStore.save(VehicleCommandStatus(actionLabel: label, sentAt: Date(), verified: verified))
        }
        p.onPostProximityCommandNotice = { [self] kind, failure in
            self.postProximityCommandNotice(kind: kind, failure: failure)
        }
        p.locationAllowed = { [self] in
            ProximityLocationPolicy.allows(restrictToHome: p.restrictToHome,
                                           geofenceEnabled: self.model.geofence.enabled,
                                           insideHome: self.model.geofence.isInsideHome)
        }
        p.onRequestUnlockPrompt = { [self] in
            NotificationPoster.post(ProximityUnlockPrompt.draft(vin: self.vehicle.vin), using: self.notificationPoster)
        }
        p.onSetProximityEnabled = { [self] enabled in
            self.setProximityEnabled(enabled) ?? false
        }
        p.onSetKeepBLEConnected = { [self] value in
            self.keepBLEConnected = value
        }
        p.onShowCommands = { [self] in
            self.showCommands = true
        }
        p.onStopLink = { [self] in
            self.model.link.stop()
        }
        p.onStartLinkIfNeeded = { [self] in
            if self.ble.state.isDisconnected || self.ble.state.isFailed { self.model.link.start() }
        }
        p.onConfigureLink = { [self] in
            self.model.link.configure(vin: self.vehicle.vin, isShared: self.vehicle.isShared)
        }
        p.onAuthenticateBLEIfNeeded = { [self] in
            Task { await self.authenticateBLE() }
        }
        p.onSetPendingAutomaticCommand = { [self] kind, at in
            self.vm.pendingAutomaticCommandKind = kind
            self.vm.pendingAutomaticCommandAt = at
        }
    }
}
