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
            dataRemainingPercent: model.cloud.dataRemainingPercent,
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
        guard !vm.isBusy else {
            // Meşgulken atlanan yenileme: canlı verinin neden gecikebildiğini tanıda görmek için.
            ble.recordDiagnostic("yenileme atlandı · meşgul")
            return
        }
        vm.isBusy = true
        error = nil
        defer { vm.isBusy = false }
        do {
            let response = try await model.api.details(for: vehicle)
            let parsed = try VehicleTelemetry(data: Data(response.utf8))
            // Yalnız alan adlarını kaydeder; değer, VIN ve token yazılmaz.
            ble.recordDiagnostic("api_keys · details: \(Self.keyNames(response))")
            applyVehicleAppearance(fromVehicleInfo: Data(response.utf8))
            try Task.checkCancellation()
            let cloudReceivedAt = Date()
            vm.telemetry = parsed
            vm.extras = VehicleExtras(data: Data(response.utf8))
            vm.updatedAt = parsed.vehicleUpdatedAt ?? cloudReceivedAt
            vm.cloudReceivedAt = cloudReceivedAt
            model.cloudReceivedAt = cloudReceivedAt
            // Ham sürüş modu değerini tanıya yaz: ekranda gösterilen metinle
            // araç durumu uyuşmazsa ham `DRIVEMODE_*` değeriyle ayrım yapılır.
            // VIN/anahtar içermez.
            ble.recordDiagnosticIfChanged(key: "driveMode", "vehicleInfo · driveMode=\(parsed.driveMode ?? "yok")")
            // Güncel sürüş değerleri (VIN/token yok). "Veri gelmiyor" durumunda
            // sunucunun ne döndüğünü görmek için.
            ble.recordDiagnosticIfChanged(key: "currentTrip", Self.currentTripSummary(response))
            vm.facingError = nil
            if let odo = parsed.odometerKM {
                drivingStats.record(odometer: odo, batteryPercent: parsed.batteryPercent)
            }
            checkTirePressure(parsed.tires)
            checkAuxiliaryBattery(parsed.auxiliaryBatteryPercent)
            checkChargingTarget(parsed)
            model.noteCloudTelemetry(parsed, receivedAt: cloudReceivedAt)
        } catch is CancellationError {
            return
        } catch {
            self.vm.facingError = .from(error)
        }
    }
}

extension DashboardView {
    /// Güncel sürüşün ham değerlerini kısa metin olarak döner (değer, VIN yok).
    static func currentTripSummary(_ json: String) -> String {
        guard let root = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any],
              let info = root["lastTripInfo"] as? [String: Any] else {
            return "trips · lastTripInfo yok"
        }
        return ["currentTrip", "myTrip", "lastChargeTrip"].map { key in
            tripLine(key, info[key] as? [String: Any])
        }.joined(separator: " | ")
    }

    private static func tripLine(_ name: String, _ trip: [String: Any]?) -> String {
        guard let trip else { return "\(name)=yok" }
        func text(_ value: Any?) -> String {
            guard let value, !(value is NSNull) else { return "null" }
            return "\(value)"
        }
        let duration = trip["duration"] as? [String: Any]
        return "\(name) distance=\(text(trip["distance"])) avgSpeed=\(text(trip["avgSpeed"])) "
            + "avgConsumptions=\(text(trip["avgConsumptions"])) "
            + "hours=\(text(duration?["hours"])) minutes=\(text(duration?["minutes"])) "
            + "updatedOn=\(text(trip["updatedOn"]))"
    }

    /// Yanıtın anahtar adlarını (değer yok) düz liste olarak döner; en çok 80 ad.
    /// Araç bağlantı durumu gibi yeni alanları bulmak için (geliştirme).
    static func keyNames(_ json: String) -> String {
        guard let root = try? JSONSerialization.jsonObject(with: Data(json.utf8)) else { return "okunamadı" }
        var names: [String] = []
        func walk(_ value: Any, _ path: String, _ depth: Int) {
            guard names.count < 80, depth < 4 else { return }
            if let dict = value as? [String: Any] {
                for (k, v) in dict.sorted(by: { $0.key < $1.key }) {
                    names.append(path + k)
                    walk(v, path + k + ".", depth + 1)
                }
            } else if let arr = value as? [Any], let first = arr.first {
                walk(first, path + "[].", depth + 1)
            }
        }
        walk(root, "", 0)
        return names.joined(separator: ",")
    }
}
