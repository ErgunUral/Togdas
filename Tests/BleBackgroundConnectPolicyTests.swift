import CoreBluetooth
import XCTest
@testable import ToqdasCore

final class BleBackgroundConnectPolicyTests: XCTestCase {
    func testForegroundKeepsFourSecondWatchdog() {
        XCTAssertEqual(BleBackgroundConnectPolicy.connectWatchdog(isBackground: false), 4)
    }

    func testBackgroundHasNoWatchdogSoPendingConnectSurvives() {
        XCTAssertNil(BleBackgroundConnectPolicy.connectWatchdog(isBackground: true))
    }

    func testBackgroundWithKnownPeripheralReconnectsImmediately() {
        XCTAssertEqual(BleBackgroundConnectPolicy.reconnectDelay(
            policyDelay: 60, isBackground: true, hasKnownPeripheral: true), 0)
    }

    func testForegroundOrUnknownPeripheralKeepsPolicyDelay() {
        XCTAssertEqual(BleBackgroundConnectPolicy.reconnectDelay(
            policyDelay: 60, isBackground: false, hasKnownPeripheral: true), 60)
        XCTAssertEqual(BleBackgroundConnectPolicy.reconnectDelay(
            policyDelay: 6, isBackground: true, hasKnownPeripheral: false), 6)
    }
}

final class KnownPeripheralStoreTests: XCTestCase {
    private func store() -> KnownPeripheralStore {
        let suite = "KnownPeripheralStoreTests.\(UUID().uuidString)"
        return KnownPeripheralStore(defaults: UserDefaults(suiteName: suite)!)
    }

    func testSaveLoadIsPerVinAndCaseInsensitive() {
        let s = store()
        let id = UUID()
        s.save(id, vin: "abc123")
        XCTAssertEqual(s.identifier(vin: "ABC123"), id)
        XCTAssertNil(s.identifier(vin: "OTHER"))
    }

    func testEmptyVinIsIgnored() {
        let s = store()
        s.save(UUID(), vin: "")
        XCTAssertNil(s.identifier(vin: ""))
    }

    func testClearRemovesIdentifier() {
        let s = store()
        s.save(UUID(), vin: "V1")
        s.clear(vin: "V1")
        XCTAssertNil(s.identifier(vin: "V1"))
    }

    func testKeyStoresOnlyIdentifierNamespace() {
        XCTAssertEqual(KnownPeripheralStore.key(vin: "v1"), "toqdas.ble.peripheral.v1.V1")
    }
}

private final class BackgroundFakeTransport: BLETransporting {
    weak var delegate: BLETransportDelegate?
    var state: CBManagerState = .poweredOn
    var isRadioOn: Bool { state == .poweredOn }
    private(set) var scans = 0
    private(set) var retrieveRequests: [UUID] = []

    func startScan(allowDuplicates: Bool) { scans += 1 }
    func stopScan() {}
    func connect(_ peripheral: CBPeripheral) {}
    func disconnect() {}
    func stop() {}
    func retrievePeripheral(identifier: UUID) -> CBPeripheral? {
        retrieveRequests.append(identifier)
        return nil
    }
}

@MainActor
final class BleBackgroundStartTests: XCTestCase {
    func testBackgroundStartWithoutKnownPeripheralFallsBackToScanAndLogs() {
        let transport = BackgroundFakeTransport()
        let ble = BleConnection(transport: transport)
        ble.isAppInBackground = true
        let startedAt = Date()
        let vin = "TESTVIN\(UUID().uuidString.prefix(8))"
        ble.start(vin: vin)
        defer { ble.stop() }
        XCTAssertEqual(transport.scans, 1)
        XCTAssertFalse(ble.hasKnownPeripheral)
        // Tanı deposu kalıcı ve sınırlı: yalnız bu testten sonraki satırlar.
        let added = ble.diagnosticEvents.filter { $0.timestamp >= startedAt }
        XCTAssertTrue(added.contains { $0.message.contains("gatt_scan_background") })
    }

    func testForegroundStartDoesNotLogBackgroundScan() {
        let transport = BackgroundFakeTransport()
        let ble = BleConnection(transport: transport)
        let startedAt = Date()
        ble.start(vin: "TESTVIN\(UUID().uuidString.prefix(8))")
        defer { ble.stop() }
        XCTAssertEqual(transport.scans, 1)
        let added = ble.diagnosticEvents.filter { $0.timestamp >= startedAt }
        XCTAssertFalse(added.contains { $0.message.contains("gatt_scan_background") })
    }

    func testRestoredPendingConnectionIsReusedNotRescanned() {
        XCTAssertTrue(BleBackgroundConnectPolicy.canReuse(.disconnected))
        XCTAssertTrue(BleBackgroundConnectPolicy.canReuse(.connecting), "restore sonrası iOS'un bekleyen isteği sahiplenilmeli")
        XCTAssertTrue(BleBackgroundConnectPolicy.canReuse(.connected))
        XCTAssertFalse(BleBackgroundConnectPolicy.canReuse(.disconnecting))
    }

    func testParkGuardPausesRepeatedBackgroundDrops() {
        // Üst üste 2 park kopması: 15 dk, sonra 30 dk (tavan).
        XCTAssertNil(BleBackgroundConnectPolicy.parkPause(isBackground: true, consecutiveWeakDrops: 1, pauseLevel: 0))
        XCTAssertEqual(BleBackgroundConnectPolicy.parkPause(isBackground: true, consecutiveWeakDrops: 2, pauseLevel: 0), 900)
        XCTAssertEqual(BleBackgroundConnectPolicy.parkPause(isBackground: true, consecutiveWeakDrops: 5, pauseLevel: 1), 1800)
        XCTAssertEqual(BleBackgroundConnectPolicy.parkPause(isBackground: true, consecutiveWeakDrops: 9, pauseLevel: 4), 1800)
    }

    func testParkGuardOffWhenForegroundOrNoRepeatedDrops() {
        XCTAssertNil(BleBackgroundConnectPolicy.parkPause(isBackground: false, consecutiveWeakDrops: 9, pauseLevel: 0), "ön plan: normal")
        XCTAssertNil(BleBackgroundConnectPolicy.parkPause(isBackground: true, consecutiveWeakDrops: 0, pauseLevel: 0), "kopma yok: normal")
    }

    func testShortBackgroundSessionCountsAsParkDropEvenWhenSignalIsStrong() {
        // Gece kaydı: sinyal −80/−87 arasında gidip geliyor, oturum ~60 sn.
        XCTAssertTrue(BleBackgroundConnectPolicy.isParkShortSession(59))
        XCTAssertTrue(BleBackgroundConnectPolicy.isParkShortSession(119.9))
        XCTAssertFalse(BleBackgroundConnectPolicy.isParkShortSession(120))
        XCTAssertFalse(BleBackgroundConnectPolicy.isParkShortSession(3600))
        XCTAssertFalse(BleBackgroundConnectPolicy.isParkShortSession(nil), "bilinmeyen süre sayılmaz")
        XCTAssertFalse(BleBackgroundConnectPolicy.isParkShortSession(.nan))
    }
}
