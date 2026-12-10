import SwiftUI

extension DashboardView {

    // MARK: - Sesli komutlar

    func handleVoiceUtterance(_ text: String) -> String {
        let parsed = VoiceCommandParser().parseDetailed(text)
        VoiceLog.debug("komut: \(parsed.command) güven: \(parsed.confidence)")

        switch parsed.command {
        case .status(let topic):
            return voiceStatusResponse(topic)
        case .nearbyStations:
            return voiceNearbyStationsResponse()
        case .unknown:
            if let chat = VoiceChat().reply(for: text) {
                VoiceLog.debug("sohbet: \(chat.topic)")
                return chat.text
            }
            return voiceCommandResponse(parsed.command)
        default:
            return voiceCommandResponse(parsed.command)
        }
    }

    var voiceContext: VoiceContext {
        VoiceContext(
            linkReady: ble.state.isReady,
            telemetryAge: ble.telemetry.map { Date().timeIntervalSince($0.receivedAt) },
            deviceUnlocked: UIApplication.shared.isProtectedDataAvailable,
            climateServiceAvailable: false,
            previewActionsEnabled: true
        )
    }

    /// Android `nearby_stations` paritesi, iOS kuralıyla: telefon konumu
    /// paylaşılmaz ve mesafe sıralaması yapılmaz; kayıtlı EPDK kataloğunun
    /// gerçek özeti söylenir, tazeleme arka planda tetiklenir (rate-limit'e
    /// saygılı `load()`). Veri yoksa "henüz yüklenmedi" denir, sayı uydurulmaz.
    func voiceNearbyStationsResponse() -> String {
        Task { @MainActor in
            _ = try? await EPDKStationService.shared.load()
        }
        guard let summary = EPDKStationService.cachedCatalogSummary() else {
            return "EPDK istasyon kataloğu henüz yüklenmedi; istasyonlar sekmesine girince ilk veri çekilir. Telefon konumu paylaşmadığım için mesafe sıralaması yapmıyorum."
        }
        let time = TurkishFormat.date(summary.fetchedAt, format: "HH:mm")
        return "EPDK kataloğu yüklü: \(summary.stationCount) istasyon, saat \(time) verisi. Telefon konumu paylaşmadığım için mesafe sıralaması yapmıyorum; arama istasyonlar sekmesinde."
    }

    func voiceCommandResponse(_ command: VoiceCommand) -> String {
        let decision = VoiceCommandPolicy().decide(command, context: voiceContext)

        switch decision {
        case .read(let topic):
            return voiceStatusResponse(topic)
        case .speak(let text), .reject(let text):
            return text
        case .confirm(_, let prompt):
            guard let dashboardCommand = dashboardCommand(for: command) else {
                return "Bu komut için onay ekranı yok."
            }
            voiceSourcedConfirm = true
            showVoice = false
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 500_000_000)
                alert = .confirm(dashboardCommand)
            }
            return prompt + " Onay ekranını açıyorum."
        case .execute(let command):
            if case .climate(let on, let temperature) = command {
                // Klima bulut komutu; BLE kapısı yok. Onaydan sonra gönderilir.
                if let temperature, (16...30).contains(temperature) {
                    climate.targetTemperature = Double(temperature)
                }
                Task { await climate.setClimate(on: on) }
                return on
                    ? "Klima açılıyor; sonucu araç durumundan doğrulayacağım."
                    : "Klima kapatılıyor; sonucu araç durumundan doğrulayacağım."
            }
            if case .automaticLock(let on) = command, let on {
                setProximityEnabled(on)
                return on
                    ? "Otomatik kilit etkinleştirildi."
                    : "Otomatik kilit kapatıldı."
            }
            if case .autoOff(let enabled, let minutes) = command {
                return applyVoiceAutoOff(enabled: enabled, minutes: minutes)
            }
            return "\(command.actionLabel ?? "Komut") için onay gerekiyor."
        case .authenticate(let command, _):
            return "\(command.actionLabel ?? "Komut") için onay ve Face ID gerekiyor."
        }
    }

    /// Sesli autoOff uygulaması: yalnız belirtilen alan değişir (Android
    /// "belirtilmeyen alanı gönderme" kuralı). Süre aralığı dışı değer
    /// politikada yakalanır; burada savunmacı olarak da reddedilir.
    /// Sayaç anahtarı kapalıysa süre yine kaydedilir ve durum dürüstçe söylenir.
    func applyVoiceAutoOff(enabled: Bool?, minutes: Int?) -> String {
        var parts: [String] = []
        if let enabled {
            setProximityAutoOffEnabled(enabled)
            parts.append(enabled
                ? "Otomatik kapanma sayacı açıldı."
                : "Otomatik kapanma sayacı kapatıldı.")
        }
        if let minutes {
            guard ProximityAutoOffPolicy.allowedMinutes.contains(minutes) else {
                return "Süre 1 ile 1440 dakika arasında olmalı; değişiklik yapmadım."
            }
            proximity.autoOffMinutes = 0
            proximity.autoOffCustomText = String(minutes)
            proximitySettings.setAutoOffCustomMinutes(minutes, vin: vehicle.vin)
            let counterNote = proximity.autoOffEnabled
                ? ""
                : " Sayaç şu an kapalı; açmak için yakınlık kartındaki anahtarı kullan."
            parts.append("Otomatik kapanma süresi \(minutes) dakika olarak ayarlandı.\(counterNote)")
        }
        return parts.isEmpty
            ? "Bu tercihi yakınlık kartından yönetebilirsin."
            : parts.joined(separator: " ")
    }

    func dashboardCommand(for command: VoiceCommand) -> DashboardCommand? {
        switch command {
        case .lock: return .lock
        case .unlock: return .unlock
        case .trunk(let open): return open ? .trunkOpen : .trunkClose
        case .windows(let open): return open ? .windowsOpen : .windowsClose
        case .automaticLock(let on): return on == true ? .automaticLockOn : on == false ? .automaticLockOff : nil
        case .climate(let on, let temperature):
            // Sesli komuttaki hedef sıcaklık korunur; onay sonrası komut
            // doğrudan bu hedefle gider.
            if let temperature, (16...30).contains(temperature) {
                climate.targetTemperature = Double(temperature)
            }
            return on ? .climateOn : .climateOff
        default: return nil
        }
    }

    func voiceStatusResponse(_ topic: VoiceStatusTopic) -> String {
        switch topic {
        case .battery:
            var parts: [String] = []
            if let percent = vm.telemetry?.batteryPercent, percent.isFinite {
                parts.append("Batarya yüzde \(Int(percent.rounded()))")
            } else {
                parts.append("Batarya bilgisi yok")
            }
            if let range = vm.telemetry?.rangeKM, range.isFinite {
                parts.append("menzil \(Int(range.rounded())) kilometre")
            }
            return parts.joined(separator: ", ") + "." + voiceCloudAgeNote()

        case .range:
            guard let range = vm.telemetry?.rangeKM, range.isFinite else {
                return "Menzil bilgisi yok."
            }
            return "Menzil \(Int(range.rounded())) kilometre." + voiceCloudAgeNote()

        case .locks:
            guard let state = ble.telemetry else {
                return "Kapı durumu için araç bağlantısı yok."
            }
            guard let locked = state.isLocked else {
                return "Kilit durumu doğrulanamıyor."
            }
            var answer = locked ? "Kapılar kilitli." : "Kapılar kilit açık."
            if state.openDoorCount > 0 {
                answer += " \(state.openDoorCount) kapı açık görünüyor."
            }
            return answer + " Son araç verisi \(voiceAge(state.receivedAt))."

        case .trunk:
            guard let state = ble.telemetry else {
                return "Bagaj durumu için araç bağlantısı yok."
            }
            let open = state.trunkAjar == 1
            return (open ? "Bagaj açık." : "Bagaj kapalı.") + " Son araç verisi \(voiceAge(state.receivedAt))."

        case .windows:
            return "Cam konumu araç telemetrisinde yok. Açmak veya kapatmak için sesli komut verebilirsin; onay ister."

        case .climate:
            guard climate.isKnown, let measuredAt = climate.statusAt else {
                return "Klima durumu bilinmiyor."
            }
            let answer = climate.isOn ? "Klima açık." : "Klima kapalı."
            guard Date().timeIntervalSince(measuredAt) >= 300 else { return answer }
            return answer + " Son veri \(voiceAge(measuredAt))."

        case .charging:
            let label = chargingLabel
            return label == "—" ? "Şarj durumu bilinmiyor." : "Şarj durumu: \(label)." + voiceCloudAgeNote()

        case .tirePressure:
            guard let telemetry = vm.telemetry, telemetry.tirePressureAvailable, !telemetry.tires.isEmpty else {
                return "Lastik basıncı verisi yok."
            }
            let readings = telemetry.tires.map { tire in
                "\(tire.position.title) \(tire.pressurePSI.map(voiceDecimal) ?? "—")"
            }
            return "Lastik basınçları: " + readings.joined(separator: ", ") + " PSI." + voiceCloudAgeNote()

        case .outsideTemperature:
            guard let temperature = vm.telemetry?.outsideTemperatureC, temperature.isFinite else {
                return "Dış sıcaklık bilgisi yok."
            }
            return "Dış sıcaklık \(voiceDecimal(temperature)) derece." + voiceCloudAgeNote()

        case .odometer:
            guard let kilometers = vm.telemetry?.odometerKM, kilometers.isFinite else {
                return "Odometre bilgisi yok."
            }
            return "Odometre \(Int(kilometers.rounded())) kilometre." + voiceCloudAgeNote()

        case .auxiliaryBattery:
            guard let percent = vm.telemetry?.auxiliaryBatteryPercent, percent.isFinite else {
                return "12 V akü bilgisi yok."
            }
            if let assessment = AuxiliaryBatteryPolicy.assess(percent) {
                let level = assessment.isCritical ? "Dikkat: 12 V akü kritik düşük" : "Not: 12 V akü zayıf"
                return "\(level), yüzde \(assessment.percent). Şarj ve bakım kontrolü önerilir." + voiceCloudAgeNote()
            }
            return "12 V akü yüzde \(Int(percent.rounded()))." + voiceCloudAgeNote()
        }
    }

    func voiceAge(_ date: Date) -> String {
        let seconds = max(0, Int(Date().timeIntervalSince(date)))
        if seconds < 2 { return "az önce" }
        if seconds < 60 { return "\(seconds) saniye önce" }
        return "\(seconds / 60) dakika önce"
    }

    /// Bulut telemetrisi 5 dakikadan eskiyse yanıta verinin yaşını ekler.
    func voiceCloudAgeNote() -> String {
        guard let updatedAt = vm.updatedAt else { return "" }
        let seconds = Date().timeIntervalSince(updatedAt)
        guard seconds >= 300 else { return "" }
        if seconds < 3_600 {
            return " Son veri \(max(1, Int(seconds / 60))) dakika önce."
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.dateFormat = "d MMMM HH:mm"
        return " Son veri \(formatter.string(from: updatedAt))."
    }

    func voiceDecimal(_ value: Double) -> String {
        TurkishFormat.decimal(value, digits: 1)
    }

    func requestWindowCommand(_ command: DashboardCommand) {
        guard ble.state.isReady else {
            showCommands = true
            return
        }
        alert = .confirm(command)
    }
}
