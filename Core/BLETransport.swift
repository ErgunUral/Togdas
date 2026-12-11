import CoreBluetooth
import Foundation

/// CoreBluetooth merkezi (central) yaşam döngüsünü BLE oturumundan ayırır.
/// Tarama, bağlanma, kopma ve durum geri yükleme yalnız bu katmanda kalır;
/// el sıkışma ve komut mantığı `BleConnection` içinde devam eder.
protocol BLETransportDelegate: AnyObject {
    func transportDidUpdateState(_ managerState: CBManagerState)
    func transportDidRestore(peripheral: CBPeripheral, count: Int, plan: BleRestorePlan)
    func transportDidDiscover(peripheral: CBPeripheral, name: String, rssi: Int)
    func transportDidConnect(peripheral: CBPeripheral)
    func transportDidFailToConnect(peripheral: CBPeripheral, error: Error?)
    func transportDidDisconnect(peripheral: CBPeripheral, error: Error?)
}

protocol BLETransporting: AnyObject {
    var delegate: BLETransportDelegate? { get set }
    var state: CBManagerState { get }
    var isRadioOn: Bool { get }
    func startScan(allowDuplicates: Bool)
    func stopScan()
    func connect(_ peripheral: CBPeripheral)
    func disconnect()
    func stop()
    /// Daha önce bağlanılmış aracı tanıtıcısıyla, taramasız bulur.
    func retrievePeripheral(identifier: UUID) -> CBPeripheral?
}

extension BLETransporting {
    func retrievePeripheral(identifier: UUID) -> CBPeripheral? { nil }
}

final class BLETransport: NSObject, CBCentralManagerDelegate, BLETransporting {
    weak var delegate: BLETransportDelegate? {
        didSet {
            // CBCentralManager init sırasında durum bildirimi kaybolmasın:
            // delegate bağlanınca bilinen son durum bir kez iletilir.
            let current = state
            if current != .unknown {
                delegate?.transportDidUpdateState(current)
            }
        }
    }

    private var central: CBCentralManager?
    private(set) var peripheral: CBPeripheral?
    /// `willRestoreState` radyo durumu henüz bilinmezken gelir; geri yüklenen
    /// çevrebirimler radyo açılınca işlenmek üzere bekletilir.
    private var pendingRestored: [CBPeripheral]?

    override init() {
        super.init()
        central = CBCentralManager(
            delegate: self,
            queue: .main,
            options: [CBCentralManagerOptionRestoreIdentifierKey: "com.toqdas.ios.central"]
        )
    }

    var state: CBManagerState { central?.state ?? .unknown }
    var isRadioOn: Bool { state == .poweredOn }

    func startScan(allowDuplicates: Bool) {
        guard isRadioOn else { return }
        central?.scanForPeripherals(
            withServices: nil,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: allowDuplicates]
        )
    }

    func stopScan() {
        central?.stopScan()
    }

    func connect(_ peripheral: CBPeripheral) {
        guard isRadioOn else { return }
        self.peripheral = peripheral
        central?.connect(peripheral, options: nil)
    }

    func disconnect() {
        if let peripheral {
            central?.cancelPeripheralConnection(peripheral)
        }
        peripheral = nil
    }

    func stop() {
        stopScan()
        disconnect()
    }

    func retrievePeripheral(identifier: UUID) -> CBPeripheral? {
        guard isRadioOn else { return nil }
        return central?.retrievePeripherals(withIdentifiers: [identifier]).first
    }

    // MARK: - CBCentralManagerDelegate

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        // Geri yükleme önce işlenir: BleConnection `start()` çağrısından önce
        // bilinen çevrebirimi öğrenmiş olur.
        if central.state == .poweredOn { deliverPendingRestore() }
        delegate?.transportDidUpdateState(central.state)
    }

    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String: Any]) {
        // iOS bu çağrıyı `centralManagerDidUpdateState`'ten ÖNCE yapar; radyo
        // durumu henüz bilinmez. Eskiden `guard isRadioOn` burada çıkıyordu ve
        // restore hiç işlenmiyordu. Radyo açılınca işlenmek üzere bekletilir.
        guard let restored = dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral],
              !restored.isEmpty else { return }
        pendingRestored = restored
        if isRadioOn { deliverPendingRestore() }
    }

    private func deliverPendingRestore() {
        guard let restored = pendingRestored, let peripheral = restored.first else { return }
        pendingRestored = nil
        let plan = BleRestorePlan.evaluate(
            restoredCount: restored.count,
            systemConnected: peripheral.state == .connected,
            isRadioOn: isRadioOn
        )
        // Bağlantı kararı BleConnection'dadır (çevrebirimi kendi tarafında da
        // kaydetmesi gerekir; aksi halde didConnect `===` kontrolünde düşer).
        delegate?.transportDidRestore(peripheral: peripheral, count: restored.count, plan: plan)
    }

    func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let advertised = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let name = peripheral.name ?? advertised ?? "bilinmiyor"
        delegate?.transportDidDiscover(peripheral: peripheral, name: name, rssi: RSSI.intValue)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard peripheral === self.peripheral else { return }
        delegate?.transportDidConnect(peripheral: peripheral)
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        guard peripheral === self.peripheral else { return }
        delegate?.transportDidFailToConnect(peripheral: peripheral, error: error)
        if self.peripheral === peripheral {
            self.peripheral = nil
        }
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        guard peripheral === self.peripheral else { return }
        delegate?.transportDidDisconnect(peripheral: peripheral, error: error)
        if self.peripheral === peripheral {
            self.peripheral = nil
        }
    }
}
