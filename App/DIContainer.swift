import Foundation

/// Uygulama seviyesi bağımlılık konteyneri.
/// Mevcut `GarageModel` monolitik container'ın yerine geçecek şekilde
/// tasarlanmıştır; henüz GarageModel refactor edilmedi (Faz 4).
/// Protokol tabanlı soyutlama sayesinde testlerde mock enjeksiyonu mümkündür.
struct DIContainer {
    let api: any ToggAPIClient
    let ble: any BLEService
    let preferences: GaragePreferences

    static func live() -> DIContainer {
        DIContainer(
            api: ToggAPI(),
            ble: BleConnection(),
            preferences: GaragePreferences()
        )
    }

    static func mock(
        api: any ToggAPIClient = MockAPIClient(),
        ble: any BLEService = MockBLEService(),
        preferences: GaragePreferences = GaragePreferences()
    ) -> DIContainer {
        DIContainer(api: api, ble: ble, preferences: preferences)
    }
}

// MARK: - Mock implementations (test/preview)

final class MockAPIClient: ToggAPIClient {
    func hasSession() throws -> Bool { true }
    func logout() throws {}
    func login(code: String, verifier: String) async throws {}
    func vehicles() async throws -> [Vehicle] { [] }
    func details(for vehicle: Vehicle) async throws -> String { "" }
    func climateStatus(vin: String) async throws -> ClimateStatus { ClimateStatus(active: false, temperature: 20.0) }
    func setClimate(vin: String, active: Bool, temperature: Double) async throws -> ClimateCommandResult { ClimateCommandResult(requestId: "", status: "ok", code: "0") }
    func driveExperience(vin: String, kind: String, period: String, offset: Int, anchor: String?, id: String?) async throws -> Data { Data() }
    func serviceCards(for vin: String) async throws -> Data { Data() }
    func notifications() async throws -> Data { Data() }
    func supportTickets() async throws -> Data { Data() }
    func subscriptions() async throws -> Data { Data() }
    func ticketNotes(for ticketId: String) async throws -> Data { Data() }
    func checkPhoneRelation(publicKey: String, language: String, platform: String) async throws -> Data { Data() }
    func acceptSharedKeyInvitation(vin: String, invitationURL: String) async throws {}
    func readSharedCertificate(vin: String) async throws -> CertificateRecord { CertificateRecord(certificateBase64: "", carPublicKey: "") }
    func getCertificate(phonePublicKey: String, vin: String, isOwner: Bool) async throws -> Data { Data() }
    func createCertificate(phonePublicKey: String, vin: String, shortCertificateBase64: String?, isOwnerCertificate: Bool) async throws -> Data { Data() }
    func ensureCertificate(vin: String, phonePublicKeyHex: String, overwriteOwner: Bool, isShared: Bool) async throws -> CertificateRecord { CertificateRecord(certificateBase64: "", carPublicKey: "") }
    func claimCar(ownerPublicKey: String, vin: String, overwritePhoneRelation: Bool) async throws -> Data { Data() }
    func accountUUID() throws -> String { "mock-uuid" }
    func accountEmail() -> String? { "mock@test.com" }
}

final class MockBLEService: BLEService {
    var state: BleConnection.State = .disconnected
    var telemetry: BleTelemetry? = nil
    var rssi: Int? = nil
    var rssiUpdatedAt: Date? = nil
    var lastEvent: String = ""
    var needsRepair: Bool = false
    var pairingRequired: Bool = false
    var isRadioAvailable: Bool = true
    var vin: String = ""
    var diagnosticEvents: [BLEDiagnosticEvent] = []

    func start(vin: String?, clearRepair: Bool) {}
    func stop(keepTelemetry: Bool) {}
    func disconnect() {}
    func connect(to peripheral: CBPeripheral) {}
    func lock() -> Bool { true }
    func unlock() -> Bool { true }
    func trunkOpen() -> Bool { true }
    func trunkClose() -> Bool { true }
    func windowsOpen() -> Bool { true }
    func windowsClose() -> Bool { true }
    func driveAuthorize() -> Bool { true }
    func recordDiagnostic(_ message: String) {}
    func clearDiagnosticEvents() {}
    func setProximityRSSIPollInterval(_ interval: TimeInterval?) {}
}
EOF
echo "created"