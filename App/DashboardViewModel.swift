import Foundation
import Combine

/// Dashboard orkestrasyon state'i (P3-04).
/// UI sheet boolean'ları View'da kalır; veri/akış state'i burada tutulur.
@MainActor
final class DashboardViewModel: ObservableObject {
    let model: GarageModel
    let vehicle: Vehicle

    @Published var tab: DashboardTab = .vehicle
    @Published var telemetry: VehicleTelemetry?
    @Published var extras: VehicleExtras?
    /// Araç telemetrisi içindeki `updatedOn` zamanı.
    @Published var updatedAt: Date?
    /// Telefonun API yanıtını aldığı an; araç zamanından ayrıdır.
    @Published var cloudReceivedAt: Date?
    @Published var isBusy = false
    @Published var errorText: String?
    @Published var facingError: UserFacingError?
    @Published var geofenceNotice: String?
    @Published var stateSnapshot: VehicleStateSnapshot?
    @Published var hasAuthenticatedBLE = false
    @Published var certificateProvenance: CertificateProvenance?
    @Published var readyNoticeRequested = false
    @Published var readyNoticeRequestedAt: Date?
    @Published var pendingAutomaticCommandKind: ProximityCommandNotice.Kind?
    @Published var pendingAutomaticCommandAt: Date?
    @Published var lastLockSoundCount: Int?
    @Published var auxiliaryHistory = AuxiliaryBatteryHistory()
    @Published var chargeStartPercent = 20.0
    @Published var chargeTargetPercent = 80.0
    @Published var chargeStartInitialized = false

    init(model: GarageModel, vehicle: Vehicle) {
        self.model = model
        self.vehicle = vehicle
    }
}
