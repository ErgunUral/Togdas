import Foundation
import Combine
import AVFoundation
import UIKit

/// `print` stdout'u blok tamponlar: cihazda `devicectl --console` ile canlı
/// takip edilemez. Aynı satır tamponsuz `stderr`'e de yazılır; böylece hem
/// Xcode konsolu hem cihaz konsolu anında görür.
func appLog(_ message: String) {
    // Yalnız stderr: `devicectl --console` iki akışı da yakaladığı için
    // `print` ile birlikte yazmak her satırı iki kez gösteriyordu.
    // stderr tamponsuzdur; cihazda anında akar.
    if let data = (message + "\n").data(using: .utf8) {
        FileHandle.standardError.write(data)
    }
}

/// Klima state ve API mantığı (P3-03).
@MainActor
final class ClimateViewModel: ObservableObject {
    let model: GarageModel
    let vehicle: Vehicle
    let climateSettings = ClimateSettings(store: UserDefaults.standard)

    @Published var isOn = false
    @Published var isKnown = false
    @Published var statusAt: Date?
    @Published var isBusy = false
    @Published var note: String?
    @Published var pending: Bool?
    @Published var targetTemperature = 22.0
    /// Aracın son doğrulanmış okumada bildirdiği sıcaklık (Trumore vb. başka
    /// yerden ayarlanmış olabilir). `targetTemperature` ise uygulamada seçili,
    /// bir sonraki komutta gönderilecek değerdir; ikisi karıştırılmaz.
    @Published var reportedTemperature: Double?

    /// Doğrulanmış okumanın sıcaklığını saklar ve kalıcı tanıya yazar
    /// (Trumore ile uyuşmazlıkta kanıt; değer VIN içermez).
    private func noteReported(_ value: Double?, active: Bool) {
        // Cihaz kanıtı (2026-12-11): klima açıkken araç Trumore'daki 24 °C'yi
        // bildirdi; kapanınca alan 30,0'a döndü (anlamsız). Kapalıyken değer
        // kullanılmaz; ham değer yalnız tanıya yazılır.
        reportedTemperature = active ? ClimateTemperatureDisplay.validReported(value) : nil
        let raw = value.map { String($0) } ?? "yok"
        model.ble.recordDiagnostic("climate_status · active=\(active) araçta=\(raw) seçili=\(targetTemperature)")
    }

    init(model: GarageModel, vehicle: Vehicle) {
        self.model = model
        self.vehicle = vehicle
    }

    // MARK: - Sesli uyarı (TTS)

    private let speechSynthesizer = AVSpeechSynthesizer()
    private var speechGeneration = 0

    // MARK: - Doğrulanmış açılış bildirimi

    /// Son **doğrulanmış** iklim durumu. Bildirim yalnız kapalı→açık
    /// geçişinde (ya da kullanıcı açma komutu verdikten sonra) gider;
    /// uygulama açılışında iklim zaten açıksa yanlış "açıldı" demez.
    private var lastVerifiedOn: Bool?
    /// Kullanıcı açma komutu verdi mi? Doğrulama gecikse bile ilk
    /// "açık" gözleminde bildirim gitmesini sağlar.
    private var pendingOnNotification = false
    /// Aynı aktivasyon için tekrar bildirim gönderilmesin.
    private var onNotificationSent = false

    /// Doğrulanmış durumu işler ve gerekiyorsa "Klima açıldı" bildirimi
    /// gönderir. `COMPLETED` tek başına bildirim sebebi değildir.
    private func applyVerified(_ active: Bool) {
        let was = lastVerifiedOn
        lastVerifiedOn = active
        if !active {
            pendingOnNotification = false
            onNotificationSent = false
            return
        }
        guard !onNotificationSent else { return }
        guard pendingOnNotification || was == false else { return }
        onNotificationSent = true
        pendingOnNotification = false
        ClimateNotifier.notifyOn(vehicleName: vehicle.title, temperature: reportedTemperature)
    }

    /// Klima sonucu sesli bildirilir. Ses oturumu konuşma bitince bırakılır;
    /// diğer uygulamaların sesi kısık kalmasın (VoiceAssistant ile aynı desen).
    private func speak(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        speechSynthesizer.stopSpeaking(at: .immediate)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)
        let utterance = AVSpeechUtterance(string: trimmed)
        utterance.voice = AVSpeechSynthesisVoice(language: "tr-TR")
        utterance.rate = 0.47
        speechGeneration += 1
        let generation = speechGeneration
        speechSynthesizer.speak(utterance)
        releaseSessionWhenIdle(generation: generation)
    }

    /// Konuşma bitince ses oturumunu bırakır; müzik/diğer sesler normale döner.
    /// Yeni bir uyarı başladıysa (generation değişti) eski görev sessizce çıkar.
    private func releaseSessionWhenIdle(generation: Int) {
        Task { @MainActor [weak self] in
            for _ in 0..<30 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard let self, generation == self.speechGeneration else { return }
                guard !self.speechSynthesizer.isSpeaking else { continue }
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
                return
            }
        }
    }

    var temperatureText: String { ClimateTemperatureDisplay.text(targetTemperature) }
    var displayOn: Bool { pending ?? isOn }
    var statusFresh: Bool {
        guard isKnown, let measuredAt = statusAt else { return false }
        return Date().timeIntervalSince(measuredAt) < 90
    }

    func loadTarget() {
        // 1. Önce: Kullanıcının son seçtiği sıcaklık hafızasını kontrol et
        if let lastTemp = climateSettings.lastTargetTemperature(vin: vehicle.vin),
           (16...30).contains(lastTemp) {
            targetTemperature = ClimateTargetScale.clamped(lastTemp)
            return
        }
        // 2. Sonra: Kaydedilmiş varsayılan hedefi kontrol et
        guard let stored = climateSettings.target(vin: vehicle.vin) else {
            targetTemperature = 22.0  // Default; hafızada yok
            return
        }
        if (16...30).contains(stored) {
            targetTemperature = ClimateTargetScale.clamped(stored)
        }
    }

    func refresh() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        let vin = vehicle.vin
        appLog("[CLIMATE] status query start vin=…\(vin.suffix(4))")
        do {
            let status = try await model.api.climateStatus(vin: vin)
            isOn = status.active
            isKnown = true
            statusAt = Date()
            noteReported(status.temperature, active: status.active)
            applyVerified(status.active)
            model.noteClimateVerified(vin: vin, on: status.active)
            let temperature = status.temperature.map { String($0) } ?? "unknown"
            appLog("[CLIMATE] status active=\(status.active) temperature=\(temperature) known=\(isKnown) fresh=\(statusFresh)")
            // Araçtan gelen hedef yalnızca kullanıcının kayıtlı tercihi YOKKEN
            // benimsenir. Önceki koşul `hasTarget` idi; bu anahtar uygulamada
            // hiç yazılmadığı için her yenileme kullanıcının seçtiği sıcaklığı
            // araç değeriyle eziyordu (cihazda 24 → 30 olarak gözlendi).
            if !climateSettings.hasSavedTarget(vin: vin),
               let temperature = status.temperature,
               (16...30).contains(temperature) {
                targetTemperature = ClimateTargetScale.clamped(temperature)
            }
            // ✅ YENİ: Sadece hafızada yoksa hedefi kaydet (ön tekrar yükleme önlemesi)
            if !climateSettings.hasSavedTarget(vin: vin) {
                climateSettings.saveLastTargetTemperature(targetTemperature, vin: vin)
            }
            note = ClimateTemperatureDisplay.note(active: status.active, reported: reportedTemperature,
                                                  selected: targetTemperature)
        } catch is CancellationError {
            return
        } catch {
            isKnown = false
            statusAt = nil
            reportedTemperature = nil
            note = error.localizedDescription
            let ns = error as NSError
            appLog("[CLIMATE] status query failed: \(error.localizedDescription) [\(ns.domain) \(ns.code)] info=\(ns.userInfo)")
        }
    }

    func toggle() async {
        guard !isBusy else { return }
        // Durum taze değilse uzun durum sorgusuyla komutu geciktirme: araç
        // uyurken sorgu zaman aşımına uğrar ve komut hiç gönderilmezdi.
        // Son bilinen durum varsa tersini, hiç yoksa "aç" niyetini uygula.
        let desired = isKnown ? !isOn : true
        await setClimate(on: desired)
    }

    /// Açık/kapalı komutunu doğrudan gönderir. Klima ToggAPI gRPC üzerinden
    /// çalışır; BLE hazırlığı/telemetri tazeliği şartı yoktur. Sonuç
    /// `COMPLETED` ise araç durumu ayrıca okunur; doğrulama başarısız olsa
    /// bile komut sonucu korunur.
    func setClimate(on desired: Bool) async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        let vin = vehicle.vin
        // Kullanıcı komutu verdikten sonra kısa arka plan penceresi: telefon
        // kilitlense bile doğrulama ve bildirim tamamlanabilsin.
        var backgroundTask: UIBackgroundTaskIdentifier = .invalid
        backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "klima-dogrulama") {
            guard backgroundTask != .invalid else { return }
            UIApplication.shared.endBackgroundTask(backgroundTask)
            backgroundTask = .invalid
        }
        defer {
            if backgroundTask != .invalid {
                UIApplication.shared.endBackgroundTask(backgroundTask)
            }
        }
        do {
            pending = desired
            defer { pending = nil }
            pendingOnNotification = desired
            appLog("[CLIMATE] set active=\(desired) target=\(temperatureText)")
            note = desired ? "Klima açılıyor…" : "Klima kapatılıyor…"
            let result = try await model.api.setClimate(
                vin: vin, active: desired, temperature: targetTemperature)
            appLog("[CLIMATE] set result=\(result.status) code=\(result.code)")
            guard result.status == "COMPLETED" else {
                let status = result.status.isEmpty ? "YANITSIZ" : result.status
                let code = result.code.isEmpty ? "" : " · \(result.code)"
                note = "Klima komutu \(status)\(code)"
                return
            }
            note = "Araç yanıtı doğrulanıyor…"
            do {
                let confirmed = try await model.api.climateStatus(vin: vin)
                isOn = confirmed.active
                isKnown = true
                statusAt = Date()
                noteReported(confirmed.temperature, active: confirmed.active)
                applyVerified(confirmed.active)
                model.noteClimateVerified(vin: vin, on: confirmed.active)
                appLog("[CLIMATE] verify active=\(confirmed.active) temperature=\(confirmed.temperature.map { String($0) } ?? "unknown") desired=\(desired)")
                if confirmed.active == desired {
                    note = desired ? "Klima açıldı." : "Klima kapatıldı."
                    speak(desired ? "Klima açıldı." : "Klima kapatıldı.")
                } else {
                    note = "Komut tamamlandı; araç henüz \(desired ? "açık" : "kapalı") durumu bildirmedi."
                }
            } catch {
                isKnown = false
                statusAt = nil
                reportedTemperature = nil
                appLog("[CLIMATE] verify failed: \(error.localizedDescription)")
                note = "Komut tamamlandı; durum doğrulanamadı: \(error.localizedDescription)"
            }
        } catch is CancellationError {
            return
        } catch {
            note = error.localizedDescription
        }
    }

    func applyTemperature() async {
        guard !isBusy else { return }
        if !statusFresh {
            await refresh()
        }
        guard isKnown else {
            note = "Klima durumu okunamadı; hedef \(temperatureText) kaydedildi. Klima açıkken uygulanabilir."
            return
        }
        guard isOn else {
            note = "Hedef \(temperatureText) kaydedildi; klima açıkken uygulanabilir."
            return
        }
        let vin = vehicle.vin
        isBusy = true
        defer { isBusy = false }
        do {
            note = "Hedef sıcaklık gönderiliyor…"
            appLog("[CLIMATE] temperature apply target=\(temperatureText)")
            let result = try await model.api.setClimate(vin: vin, active: true, temperature: targetTemperature)
            appLog("[CLIMATE] temperature result=\(result.status) code=\(result.code)")
            guard result.status == "COMPLETED" else {
                let status = result.status.isEmpty ? "YANITSIZ" : result.status
                let code = result.code.isEmpty ? "" : " · \(result.code)"
                note = "Sıcaklık komutu \(status)\(code)"
                return
            }
            note = "Araç yanıtı doğrulanıyor…"
            let confirmed = try await model.api.climateStatus(vin: vin)
            isOn = confirmed.active
            isKnown = true
            statusAt = Date()
            noteReported(confirmed.temperature, active: confirmed.active)
            applyVerified(confirmed.active)
            model.noteClimateVerified(vin: vin, on: confirmed.active)
            switch confirmed.temperature {
            case .some(let value) where abs(value - targetTemperature) < 0.25:
                appLog("[CLIMATE] temperature applied target=\(temperatureText) reported=\(value)")
                note = "Hedef sıcaklık \(temperatureText) olarak uygulandı."
                speak("Hedef sıcaklık \(temperatureText) olarak uygulandı.")
            case .some(let value):
                appLog("[CLIMATE] temperature mismatch target=\(temperatureText) reported=\(value)")
                note = "Komut tamamlandı; araç hedef \(TurkishFormat.decimal(value, digits: 1))°C bildirildi."
                speak("Komut tamamlandı; araç hedef \(TurkishFormat.decimal(value, digits: 1))°C bildirdi.")
            case .none:
                appLog("[CLIMATE] temperature applied but not reported")
                note = "Komut tamamlandı; araç sıcaklığı henüz bildirmedi."
            }
            // ✅ YENİ: Sıcaklık komutundan sonra hafızayı güncelle
            climateSettings.saveLastTargetTemperature(targetTemperature, vin: vin)
        } catch is CancellationError {
            return
        } catch {
            note = error.localizedDescription
        }
    }
}
