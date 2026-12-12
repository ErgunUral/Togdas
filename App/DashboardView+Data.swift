import SwiftUI

extension DashboardView {

    // MARK: - Veri

        func liveLoop() async {
        await refresh()
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: UInt64(CloudPollPolicy.liveInterval * 1_000_000_000))
            guard !Task.isCancelled else { return }
            // 12 V: arka planda bulut sorgusu yok (bkz. CloudPollPolicy).
            guard CloudPollPolicy.shouldPollLive(appActive: Self.appIsActive) else { continue }
            await refresh()
        }
    }

    @MainActor static var appIsActive: Bool { UIApplication.shared.applicationState == .active }

    /// Sertifikayı BLE bağlantısından önce hazırlar. Böylece Togg servisi
    /// yavaşladığında araç, API yanıtı beklenirken bağlantıyı düşürmez.
        func prefetchCertificate() async {
        guard let pair = try? PhoneKeyStore.keyPair(for: vehicle.vin) else { return }
        let hex = pair.publicKey.hexString
        if CertificateCache.loadCertificate(vin: vehicle.vin, phonePublicKeyHex: hex) != nil { return }
        do {
            _ = try await model.api.ensureCertificate(vin: vehicle.vin, phonePublicKeyHex: hex)
            print("[CERT] prefetch complete")
        } catch is CancellationError {
            return
        } catch {
            print("[CERT] prefetch failed: \(error.localizedDescription)")
        }
    }

        func climateLoop() async {
        climate.loadTarget()
        await climate.refresh()
        var waited: TimeInterval = 0
        var wasActive = true
        while !Task.isCancelled {
            // 15 sn'lik adımlarla bekler: ön plana dönüşte ya da klima açılınca
            // aralık hemen yeniden değerlendirilir.
            try? await Task.sleep(nanoseconds: 15_000_000_000)
            guard !Task.isCancelled else { return }
            waited += 15
            guard let interval = CloudPollPolicy.climateInterval(
                appActive: Self.appIsActive, climateOn: climate.displayOn, busy: climate.isBusy) else {
                waited = 0
                wasActive = false
                continue
            }
            let returned = !wasActive
            wasActive = true
            guard returned || waited >= interval else { continue }
            waited = 0
            await climate.refresh()
        }
    }

    /// Soğuk başlıkta ağ yanıtı gelmeden önce son bilinen bulut değerini
    /// gösterir. Yalnızca gösterim: lastik uyarısı ve sürüş istatistiği gibi
    /// yan etkiler taze veri geldikten sonra çalışır, eski değerle tetiklenmez.
    /// Kartın "Güncellendi HH:mm" satırı gerçeği söylemeye devam eder; eskiyse
    /// "Son Telemetri" rozetine döner.
        func showLastKnownCloudTelemetryIfNeeded() {
        guard vm.telemetry == nil, let cachedAt = model.cloud.updatedAt else { return }
        let summary = CloudSnapshot(
            batteryPercent: model.cloud.batteryPercent,
            rangeKM: model.cloud.rangeKM,
            outsideTemperatureC: model.cloud.outsideTemperatureC,
            insideTemperatureC: model.cloud.insideTemperatureC,
            auxiliaryBatteryPercent: model.cloud.auxiliaryBatteryPercent,
            odometerKM: model.cloud.odometerKM,
            chargingState: model.cloud.chargingState,
            updatedAt: cachedAt
        )
        vm.telemetry = VehicleTelemetry(summary: summary)
        vm.updatedAt = cachedAt
    }

        func refresh() async {
        guard !vm.isBusy else { return }
        vm.isBusy = true
        error = nil
        defer { vm.isBusy = false }
        do {
            let response = try await model.api.details(for: vehicle)
            let parsed = try VehicleTelemetry(data: Data(response.utf8))
            applyVehicleAppearance(fromVehicleInfo: Data(response.utf8))
            try Task.checkCancellation()
            vm.telemetry = parsed
            vm.updatedAt = parsed.vehicleUpdatedAt ?? Date()
            // Ham sürüş modu değerini tanıya yaz: ekranda gösterilen metinle
            // araç durumu uyuşmazsa ham `DRIVEMODE_*` değeriyle ayrım yapılır.
            // VIN/anahtar içermez.
            ble.recordDiagnosticIfChanged(key: "driveMode", "vehicleInfo · driveMode=\(parsed.driveMode ?? "yok")")
            vm.facingError = nil
            if let odo = parsed.odometerKM {
                drivingStats.record(odometer: odo, batteryPercent: parsed.batteryPercent)
            }
            checkTirePressure(parsed.tires)
            checkAuxiliaryBattery(parsed.auxiliaryBatteryPercent)
            checkChargingTarget(parsed)
            model.noteCloudTelemetry(parsed)
        } catch is CancellationError {
            return
        } catch {
            self.vm.facingError = .from(error)
        }
    }
}
