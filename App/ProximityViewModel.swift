import SwiftUI
import Combine

/// Yakınlık otomasyonu state ve mantığı.
/// DashboardView'dan çıkarılmıştır (Madde 3).
@MainActor
final class ProximityViewModel: ObservableObject {
    // MARK: - Dependencies
    let ble: BleConnection
    let vehicle: Vehicle
    let model: GarageModel

    // MARK: - State
    @Published var enabled = false
    @Published var profile: ProximityProfile = .balanced
    @Published var nearSample: Int?
    @Published var farSample: Int?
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
    @Published var lastAutoUnlockAt: Date?
    @Published var commandCooldownUntil: Date?
    @Published var commandCooldownTask: Task<Void, Never>?

    // MARK: - Settings (Core)
    let proximitySettings = ProximitySettings(store: UserDefaults.standard)
    let climateSettings = ClimateSettings(store: UserDefaults.standard)

    // MARK: - Init
    init(ble: BleConnection, vehicle: Vehicle, model: GarageModel) {
        self.ble = ble
        self.vehicle = vehicle
        self.model = model
    }

    // MARK: - Computed
    var calibration: ProximityCalibration? {
        guard let near = nearSample, let far = farSample else { return nil }
        return ProximityCalibration(nearSample: near, farSample: far)
    }

    var isCalibrationValid: Bool {
        calibration?.isValid ?? false
    }

    var commandsReady: Bool {
        guard ble.state.isReady, let telemetry = ble.telemetry else { return false }
        let age = Date().timeIntervalSince(telemetry.receivedAt)
        guard age >= 0 && age < BLECommandPolicy.telemetryFreshness else { return false }
        if let until = commandCooldownUntil, Date() < until { return false }
        return true
    }

    // MARK: - Methods (placeholder — taşınacak)
    func processRSSI(_ rssi: Int) {
        // TODO: DashboardView+Proximity.swift'ten taşı
    }
}
EOF
echo "created"