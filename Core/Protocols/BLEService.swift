import Foundation
import CoreBluetooth

/// BLE servis soyutlaması — UI ve koordinatörlerin `BleConnection`'a
/// doğrudan bağımlılığını azaltır. Test edilebilirlik için mock implementasyon
/// sağlanabilir.
///
/// Not: Bu protokol mevcut `BleConnection`'ın public yüzeyinin **alt kümesini**
/// kapsar. Tam yüzey (GATT callback'leri, transport) protokole dahil değildir.
protocol BLEService: AnyObject {
    // MARK: - Durum
    var state: BleConnection.State { get }
    var telemetry: BleTelemetry? { get }
    var rssi: Int? { get }
    var rssiUpdatedAt: Date? { get }
    var lastEvent: String { get }
    var needsRepair: Bool { get }
    var pairingRequired: Bool { get }
    var isRadioAvailable: Bool { get }
    var vin: String { get }
    var diagnosticEvents: [BLEDiagnosticEvent] { get }

    // MARK: - Yaşam döngüsü
    func start(vin: String?, clearRepair: Bool)
    func stop(keepTelemetry: Bool)
    func disconnect()
    func connect(to peripheral: CBPeripheral)

    // MARK: - Komutlar
    @discardableResult func lock() -> Bool
    @discardableResult func unlock() -> Bool
    @discardableResult func trunkOpen() -> Bool
    @discardableResult func trunkClose() -> Bool
    @discardableResult func windowsOpen() -> Bool
    @discardableResult func windowsClose() -> Bool
    @discardableResult func driveAuthorize() -> Bool

    // MARK: - Tanı
    func recordDiagnostic(_ message: String)
    func clearDiagnosticEvents()

    // MARK: - Yakınlık
    func setProximityRSSIPollInterval(_ interval: TimeInterval?)
}
