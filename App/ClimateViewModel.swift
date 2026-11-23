import Foundation
import Combine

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

    init(model: GarageModel, vehicle: Vehicle) {
        self.model = model
        self.vehicle = vehicle
    }

    var temperatureText: String { "\(TurkishFormat.decimal(targetTemperature, digits: 1))°C" }
    var displayOn: Bool { pending ?? isOn }
    var statusFresh: Bool {
        guard isKnown, let measuredAt = statusAt else { return false }
        return Date().timeIntervalSince(measuredAt) < 90
    }

    func loadTarget() {
        guard let stored = climateSettings.target(vin: vehicle.vin) else { return }
        if (16...30).contains(stored) {
            targetTemperature = stored
        }
    }

    func refresh() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        let vin = vehicle.vin
        print("[CLIMATE] status query start vin=…\(vin.suffix(4))")
        do {
            let status = try await model.api.climateStatus(vin: vin)
            isOn = status.active
            isKnown = true
            statusAt = Date()
            let temperature = status.temperature.map { String($0) } ?? "unknown"
            print("[CLIMATE] status active=\(status.active) temperature=\(temperature)")
            if !climateSettings.hasTarget(vin: vin),
               let temperature = status.temperature,
               (16...30).contains(temperature) {
                targetTemperature = temperature
            }
            note = status.active ? "Klima açık · hedef \(temperatureText)" : "Klima kapalı."
        } catch is CancellationError {
            return
        } catch {
            isKnown = false
            statusAt = nil
            note = error.localizedDescription
            print("[CLIMATE] status query failed: \(error.localizedDescription)")
        }
    }

    func toggle() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        let vin = vehicle.vin
        do {
            if !statusFresh {
                note = "Klima durumu okunuyor…"
                let status = try await model.api.climateStatus(vin: vin)
                isOn = status.active
                isKnown = true
                statusAt = Date()
                if !climateSettings.hasTarget(vin: vin),
                   let temperature = status.temperature,
                   (16...30).contains(temperature) {
                    targetTemperature = temperature
                }
            }
            let desired = !isOn
            pending = desired
            defer { pending = nil }
            note = desired ? "Klima açılıyor…" : "Klima kapatılıyor…"
            let result = try await model.api.setClimate(vin: vin, active: desired, temperature: targetTemperature)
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
                if confirmed.active == desired {
                    note = desired ? "Klima açıldı." : "Klima kapatıldı."
                } else {
                    note = "Komut tamamlandı; araç henüz \(desired ? "açık" : "kapalı") durumu bildirmedi."
                }
            } catch {
                isKnown = false
                statusAt = nil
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
        guard statusFresh, isOn else {
            note = "Hedef \(temperatureText) kaydedildi; klima açıkken uygulanabilir."
            return
        }
        let vin = vehicle.vin
        isBusy = true
        defer { isBusy = false }
        do {
            note = "Hedef sıcaklık gönderiliyor…"
            let result = try await model.api.setClimate(vin: vin, active: true, temperature: targetTemperature)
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
            switch confirmed.temperature {
            case .some(let value) where abs(value - targetTemperature) < 0.25:
                note = "Hedef sıcaklık \(temperatureText) olarak uygulandı."
            case .some(let value):
                note = "Komut tamamlandı; araç hedef \(TurkishFormat.decimal(value, digits: 1))°C bildirdi."
            case .none:
                note = "Komut tamamlandı; araç sıcaklığı henüz bildirmedi."
            }
        } catch is CancellationError {
            return
        } catch {
            note = error.localizedDescription
        }
    }
}
