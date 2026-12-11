import CoreBluetooth
import XCTest
@testable import ToqdasCore

private final class SilentTransport: BLETransporting {
    weak var delegate: BLETransportDelegate?
    var state: CBManagerState = .poweredOff
    var isRadioOn: Bool { false }
    func startScan(allowDuplicates: Bool) {}
    func stopScan() {}
    func connect(_ peripheral: CBPeripheral) {}
    func disconnect() {}
    func stop() {}
}

@MainActor
final class DiagnosticLogVolumeTests: XCTestCase {
    func testCapacityCoversLongFieldTest() {
        XCTAssertEqual(BLEDiagnosticStore.limit, 2_000)
        XCTAssertGreaterThan(BLEDiagnosticStore.saveDelay, 0)
    }

    func testIfChangedSkipsRepeatsButRecordsChanges() {
        let ble = BleConnection(transport: SilentTransport())
        let since = Date()
        ble.recordDiagnosticIfChanged(key: "driveMode", "vehicleInfo · driveMode=COMFORT")
        ble.recordDiagnosticIfChanged(key: "driveMode", "vehicleInfo · driveMode=COMFORT")
        ble.recordDiagnosticIfChanged(key: "driveMode", "vehicleInfo · driveMode=SPORT")
        let added = ble.diagnosticEvents.filter { $0.timestamp >= since && $0.message.hasPrefix("vehicleInfo") }
        XCTAssertEqual(added.map(\.message), ["vehicleInfo · driveMode=COMFORT", "vehicleInfo · driveMode=SPORT"])
    }

    func testFlushPersistsBatchedEvents() {
        let ble = BleConnection(transport: SilentTransport())
        let marker = "flush_test · \(UUID().uuidString)"
        ble.recordDiagnostic(marker)
        ble.flushDiagnostics()
        XCTAssertTrue(BLEDiagnosticStore.load().contains { $0.message == marker })
    }
}
