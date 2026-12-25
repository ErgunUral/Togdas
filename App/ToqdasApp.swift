import SwiftUI
import Combine
import UIKit
import ActivityKit
import WidgetKit
@preconcurrency import UserNotifications

@MainActor
final class GarageModel: ObservableObject {
    /// Uygulama başına tek örnek; `ToqdasApp.init` erken oluşturur (arka plan
    /// uyanmalarında WCSession/CoreBluetooth hazır olsun).
    static let shared = GarageModel()

    @Published var vehicles: [Vehicle] = []
    /// Widget/Siri bağlantısından gelen, onay bekleyen komut (onay kapısı).
    @Published var pendingShortcutCommand: ShortcutAction?
    @Published var signedIn = false
    @Published var busy = false
    @Published var facingError: UserFacingError?
    @Published var linkStatus = ""
    @Published var silentRecovery = false
    @Published var selectedVin: String?
    let api: ToggAPI
    let loginCoordinator = LoginCoordinator()
    let watch = WatchLink()
    let ble: BleConnection
    let preferences: GaragePreferences
    let proximityMonitor: ProximityDetectionMonitor
    let link: BleLinkCoordinator
    let geofence = GeofenceManager()
    private var watchCancellables = Set<AnyCancellable>()
    /// Saat snapshot gönderim darboğazı (değişim + 30 sn minimum aralık).
    private var watchSnapshotThrottle = WatchSnapshotThrottle()
    let cloudStore = CloudSnapshotStore()
    let cloud = CloudTelemetryStore()
    /// Telefonun API yanıtını aldığı son an; araç telemetrisi zamanından ayrıdır.
    var cloudReceivedAt: Date?
    private var lastWidgetReloadAt = Date.distantPast
    /// Canlı şarj gözlemi: yalnız uygulama açıkken ve telemetri gelirken ölçülür.
    @Published private(set) var chargingLive: ChargingLiveState?
    /// Tamamlanmış şarj oturumlarının geçmişi (en yeni sonda, en fazla 20).
    @Published private(set) var chargingHistory: [ChargingHistoryEntry] = []
    /// Şarj hedefi (kullanıcı seçimi; nil = kapalı). Araca komut gönderilmez.
    /// Yakınlık otomasyonu saatten geldiğinde panodaki mevcut geçiş
    /// mantığına delegasyon (ProximityCycleGuard sıfırlaması dahil).
    /// Dönen değer geçişin uygulandığını (kalibrasyon geçerli olduğunu) söyler.
    var proximityToggleHandler: ((Bool) -> Bool)?
    @Published private(set) var chargingTarget: Int?
    /// Sunucudan **doğrulanmış** son klima durumu (komut onayı değil).
    /// Saat komplikasyonu yalnız bunu gösterir.
    private var climateVerified: (vin: String, on: Bool, at: Date)?
    private var chargingRecord: ChargingSessionRecord = .empty
    private var chargingRecordVIN = ""
    private let chargingStore = ChargingSessionStore()
    private let chargingTargetStore = ChargingTargetStore()

    /// Kullanıcının şarj hedefini seçili araç için değiştirir (Kapalı/%50/%80/%90).
    func setChargingTarget(_ target: Int?) {
        guard let vin = selectedVin, !vin.isEmpty else { return }
        chargingTargetStore.save(target, vin: vin)
        chargingTarget = target
    }

    convenience init() {
        self.init(api: ToggAPI(), ble: BleConnection(), preferences: GaragePreferences())
    }

    init(api: ToggAPI, ble: BleConnection, preferences: GaragePreferences) {
        self.api = api
        self.ble = ble
        self.preferences = preferences
        self.selectedVin = preferences.selectedVin
        // BLE restore ile arka planda yeniden başlatılmışsa bağlanma bekçisiz
        // "bekleyen bağlantı" olmalı (yaklaş-aç Faz 2).
        ble.isAppInBackground = UIApplication.shared.applicationState == .background
        proximityMonitor = ProximityDetectionMonitor(ble: ble)
        link = BleLinkCoordinator(ble: ble, api: api, preferences: preferences)
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-uiTestSignedOut") {
            try? api.logout()
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestResetLook") {
            UserDefaults.standard.removeObject(forKey: StorageKeys.theme)
            UserDefaults.standard.removeObject(forKey: StorageKeys.dashboardLayout)
        }
        #endif
        do { signedIn = try api.hasSession() }
        catch { self.facingError = .from(error) }

        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-uiTestFixture") {
            // UI testi için uçtan uca oturum/ağ kurulumunu atlar; BLE yoktur ve
            // pano görevleri bu bayrakla ağ çağrısı yapmaz.
            let vehicle = Vehicle(
                vin: "TESTVIN0000000000",
                name: "UI Test Aracı",
                plate: "UI 0001",
                model: "T10X",
                access: .owner
            )
            let telemetry = VehicleTelemetry(
                batteryPercent: 78.5,
                rangeKM: 365,
                auxiliaryBatteryPercent: 65,
                chargingState: nil,
                vehicleUpdatedAt: Date(),
                odometerKM: 1_234.5,
                outsideTemperatureC: 14.5,
                insideTemperatureC: 20.0,
                brakeWarning: false,
                engineWarning: false,
                driveMode: nil,
                latitude: nil,
                longitude: nil,
                tirePressureAvailable: true,
                tires: TirePosition.allCases.map {
                    TireReading(position: $0, pressurePSI: 35, temperatureC: nil)
                }
            )
            vehicles = [vehicle]
            selectedVin = vehicle.vin
            signedIn = true
            facingError = nil
            noteCloudTelemetry(telemetry)

            // Bütçe/bakım kartları: her açılışta bilinen duruma getir.
            // `-uiTestResetStores` temizler; `-uiTestSeedStores` temizleyip
            // sabit limit, harcama ve bakım kalemleri yazar.
            let storeArguments = ProcessInfo.processInfo.arguments
            if storeArguments.contains("-uiTestResetStores")
                || storeArguments.contains("-uiTestSeedStores") {
                let budgetStore = ChargingSpendStore(vin: vehicle.vin)
                budgetStore.clear()
                let maintenanceStore = MaintenanceStore(vin: vehicle.vin)
                maintenanceStore.items = []
                if storeArguments.contains("-uiTestSeedStores") {
                    budgetStore.setMonthlyLimit(5_000)
                    budgetStore.record(amountTRY: 4_250)
                    maintenanceStore.items = [
                        MaintenanceItem(title: "Lastik rotasyonu", dueKm: 1_500),
                        MaintenanceItem(title: "Fren bakımı", dueKm: 900),
                    ]
                }
            }
        }
        #endif
        // Soğuk başlangıçta ağ yanıtı gelmeden pano boş kalmasın: seçili VIN'in
        // son bilinen bulut değerini yükle. UI testi fixture'ı kendi verisini
        // kurduğu için önbellek yüklemesi yapılmaz.
        if signedIn, selectedVin != nil,
           !ProcessInfo.processInfo.arguments.contains("-uiTestFixture") {
            applySelectionChange()
        }

        if let selectedVin {
            // Eski sürümlerden kalan geçici paylaşılan anahtar kayıtlarını temizle.
            SharedKeyRequestStore.cleanupStaleState(vin: selectedVin)
            proximityMonitor.configure(vin: selectedVin)
            link.configure(vin: selectedVin, isShared: false)
        }

        geofence.onEnterHome = { [weak self] in
            Task { @MainActor in
                guard let self, self.ble.state.isReady else { return }
                if let recent = AutomaticCommandLedger.shared.recent(action: "unlock",
                                                                     vin: self.selectedVin ?? "",
                                                                     within: 60, excluding: .geofence) {
                    self.ble.recordDiagnostic("geofence_unlock_skipped · son açma komutu \(recent.source.rawValue) kaynaklı; çift komut engellendi")
                    return
                }
                self.ble.nextCommandSource = "geofence"
                guard self.ble.unlock() else {
                    self.ble.recordDiagnostic("geofence_unlock_failed · komut kapıda reddedildi")
                    return
                }
                AutomaticCommandLedger.shared.note(source: .geofence, action: "unlock",
                                                   vin: self.selectedVin ?? "")
            }
        }
        geofence.onExitHome = { [weak self] in
            Task { @MainActor in
                guard let self, self.ble.state.isReady else { return }
                if let recent = AutomaticCommandLedger.shared.recent(action: "lock",
                                                                     vin: self.selectedVin ?? "",
                                                                     within: 60, excluding: .geofence) {
                    self.ble.recordDiagnostic("geofence_lock_skipped · son kilitleme komutu \(recent.source.rawValue) kaynaklı; çift komut engellendi")
                    return
                }
                self.ble.nextCommandSource = "geofence"
                guard self.ble.lock() else {
                    self.ble.recordDiagnostic("geofence_lock_failed · komut kapıda reddedildi")
                    return
                }
                AutomaticCommandLedger.shared.note(source: .geofence, action: "lock",
                                                   vin: self.selectedVin ?? "")
            }
        }

        // Arka plan yakınlık algısı: yalnızca izleme; komut göndermez.
        NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.ble.isAppInBackground = true
                    self?.ble.flushDiagnostics()
                    self?.proximityMonitor.appDidEnterBackground()
                    self?.publishWatchSnapshot()
                }
            }
            .store(in: &watchCancellables)
        NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.ble.isAppInBackground = false
                    self?.proximityMonitor.appWillEnterForeground()
                    self?.link.handleForeground()
                    self?.publishWatchSnapshot()
                }
            }
            .store(in: &watchCancellables)
        ble.$rssi
            .sink { [weak self] value in
                guard let value else { return }
                Task { @MainActor in self?.proximityMonitor.feed(rssi: value) }
            }
            .store(in: &watchCancellables)
        $selectedVin
            .sink { [weak self] vin in
                guard let vin else { return }
                Task { @MainActor in
                    self?.proximityMonitor.configure(vin: vin)
                    SharedKeyRequestStore.cleanupStaleState(vin: vin)
                    let shared = self?.selectedVehicle?.isShared ?? false
                    self?.link.configure(vin: vin, isShared: shared)
                    self?.publishWidgetSnapshot()
                }
            }
            .store(in: &watchCancellables)

        // Bağlantı yaşam döngüsü panorama bağlı değil: kopmada yeniden bağlanma
        // ve önbellekli sertifikayla otomatik kimlik doğrulama burada yürür.
        ble.$state
            .dropFirst()
            .removeDuplicates(by: { $0.description == $1.description })
            .sink { [weak self] state in
                Task { @MainActor in
                    guard let self else { return }
                    if state.isReady { LockConfirmationSound.playConnectedTone() }
                    self.link.handle(state: state)
                }
            }
            .store(in: &watchCancellables)
        link.$status
            .sink { [weak self] value in
                Task { @MainActor in self?.linkStatus = value }
            }
            .store(in: &watchCancellables)
        link.$silentRecovery
            .sink { [weak self] value in
                Task { @MainActor in self?.silentRecovery = value }
            }
            .store(in: &watchCancellables)

        watch.commandHandler = { [weak self] request, reply in
            guard let self else {
                reply(WatchCommandResult(id: request.id, status: "unavailable",
                                         message: "Uygulama hazır değil.",
                                         at: Date().timeIntervalSince1970))
                return
            }
            self.handleWatchCommand(request, reply: reply)
        }

        watch.refreshHandler = { [weak self] in
            // Saat açıkça istediğinde BLE yanıtını beklemeden eski snapshot yayınlama.
            Task { @MainActor in
                guard let self else { return }
                await self.refreshVehicleTelemetryForWatch()
                await self.refreshCloudNowForWatch()
            }
        }

        ble.$telemetry
            .throttle(for: .seconds(3), scheduler: RunLoop.main, latest: true)
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.publishWatchSnapshot()
                    self?.evaluateParkReminder()
                }
            }
            .store(in: &watchCancellables)

        ble.$state
            .removeDuplicates(by: { $0.description == $1.description })
            .sink { [weak self] state in
                Task { @MainActor in
                    self?.handleLeftOpen(state: state)
                    self?.publishWatchSnapshot()
                }
            }
            .store(in: &watchCancellables)

        // Komut durumu (widget/saat "son komut" satırı) tek noktadan yayılır:
        // her çağıranın ayrıca publish etmesi beklenmez, unutulan çağrı
        // yüzeyler arası senkron kayması üretiyordu.
        NotificationCenter.default
            .publisher(for: .vehicleCommandStatusDidChange)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                Task { @MainActor in self?.publishCommandStatusChange() }
            }
            .store(in: &watchCancellables)
    }

    func login() async {
        guard !busy else { return }
        busy = true
        facingError = nil
        defer { busy = false }
        do {
            let result = try await loginCoordinator.login()
            try await api.login(code: result.code, verifier: result.verifier)
            signedIn = true
            try await load()
        } catch { self.facingError = .from(error) }
    }

    private func load() async throws {
        vehicles = try await api.vehicles()
        let appearanceStore = VehicleAppearanceStore()
        for vehicle in vehicles {
            appearanceStore.applyListMetadata(vehicle)
        }
        let previousVin = selectedVin
        if let selectedVin, !vehicles.contains(where: { $0.vin == selectedVin }) {
            self.selectedVin = vehicles.first?.vin
        } else if selectedVin == nil {
            selectedVin = vehicles.first?.vin
        }
        if selectedVin != previousVin {
            applySelectionChange()
        }
        if let selectedVin {
            preferences.selectedVin = selectedVin
            SharedKeyRequestStore.cleanupStaleState(vin: selectedVin)
            link.configure(vin: selectedVin, isShared: selectedVehicle?.isShared ?? false)
            link.startIfDesired()
        }
        watch.publish(names: vehicles.map(\.title))
        publishWatchSnapshot()
        refreshCloudIfStale()
    }

    // MARK: - Sürüş günlüğü (#6)

    /// Bulut örneğini günlüğe yazar. Örnek zamanı aracın güncelleme
    /// zamanıdır: aynı bulut verisi iki kez gelse de iki kez sayılmaz.
    @MainActor
    private func recordDrivingLog(_ telemetry: VehicleTelemetry) {
        guard let vin = selectedVin, !vin.isEmpty else { return }
        let store = DrivingLogStore()
        var log = store.load(vin: vin)
        log.record(odometerKM: telemetry.odometerKM, batteryPercent: telemetry.batteryPercent,
                   outsideC: telemetry.outsideTemperatureC, at: telemetry.vehicleUpdatedAt ?? Date())
        store.save(log, vin: vin)
    }

    // MARK: - Soğuk sabah önerisi (#5)

    static let coldMorningEnabledKey = "toqdas.coldmorning.enabled"
    static let coldMorningDepartureKey = "toqdas.coldmorning.departureMinutes"

    /// Son bilinen dış sıcaklık eşik altındaysa sıradaki kalkıştan 15 dk
    /// önceye bildirim kurar; değilse bekleyen bildirimi kaldırır. Klima
    /// kendiliğinden açılmaz (bildirim uygulamayı açar, komut onaylıdır).
    @MainActor
    func evaluateColdMorning(now: Date = Date()) {
        let defaults = UserDefaults.standard
        let enabled = defaults.bool(forKey: Self.coldMorningEnabledKey)
        let departure = defaults.object(forKey: Self.coldMorningDepartureKey) as? Int
            ?? ColdMorningPolicy.defaultDepartureMinutes
        let age = cloud.updatedAt.map { now.timeIntervalSince($0) }
        let center = UNUserNotificationCenter.current()
        guard ColdMorningPolicy.shouldSchedule(enabled: enabled, outsideC: cloud.outsideTemperatureC, readingAge: age),
              let outside = cloud.outsideTemperatureC,
              let fire = ColdMorningPolicy.nextFireDate(departureMinutes: departure, now: now) else {
            center.removePendingNotificationRequests(withIdentifiers: [ColdMorningPolicy.notificationIdentifier])
            return
        }
        let content = ColdMorningPolicy.content(outsideC: outside, departureMinutes: departure)
        NotificationPoster.post(
            NotificationPoster.Draft(identifier: ColdMorningPolicy.notificationIdentifier,
                                     title: content.title, body: content.body, timeSensitive: true),
            using: SystemNotificationPoster(),
            delay: max(1, fire.timeIntervalSince(now)))
    }

    // MARK: - Lastik yavaş kaçak (#2)

    /// Bulut lastik ölçümünü günlük geçmişe yazar; bir lastik diğerlerinden
    /// ayrışarak düşüyorsa lastik başına günde bir bildirim gönderir.
    /// Eksik ölçüm kaydedilmez (0 psi yazılmaz).
    @MainActor
    private func evaluateTireLeak(tires: [TireReading]) {
        guard let vin = selectedVin, !vin.isEmpty, !tires.isEmpty else { return }
        let store = TirePressureHistoryStore()
        var history = store.load(vin: vin)
        let now = Date()
        for tire in tires {
            history.record(position: tire.position.rawValue, psi: tire.pressurePSI, on: now)
        }
        store.save(history, vin: vin)
        let dedupe = NotificationDedupe(store: UserDefaults.standard)
        for finding in TireLeakDetector.findings(history: history, today: now) {
            let key = "toqdas.tire.leak.notified.\(vin).\(finding.position)"
            guard dedupe.shouldNotify(key: key, now: now) else { continue }
            let title = TirePosition(rawValue: finding.position)?.title ?? "Bir"
            let message = TireLeakDetector.message(finding, title: title)
            NotificationPoster.post(
                NotificationPoster.Draft(identifier: "toqdas.tire.leak.\(finding.position)",
                                         title: message.title, body: message.body),
                using: SystemNotificationPoster()) {
                    dedupe.record(key: key, now: now)
                }
            ble.recordDiagnostic("tire_leak · \(finding.position) \(finding.days) günde −\(String(format: "%.1f", finding.drop)) psi")
        }
    }

    // MARK: - Araç açık kaldı uyarısı (#1)

    /// Bağlantı hazır olduysa bir sonraki kopma "uzaklaşma adayı"dır.
    private var leftOpenArmed = false
    /// Kullanıcı ayarı; varsayılan açık.
    static let leftOpenEnabledKey = "toqdas.leftopen.enabled"
    var leftOpenEnabled: Bool {
        get { UserDefaults.standard.object(forKey: Self.leftOpenEnabledKey) as? Bool ?? true }
        set {
            UserDefaults.standard.set(newValue, forKey: Self.leftOpenEnabledKey)
            if !newValue { cancelLeftOpen(reason: "kullanıcı kapattı") }
        }
    }

    /// BLE durum geçişi: hazır → kopma anında son imzalı durum açık bir şey
    /// gösteriyorsa iOS'a 2 dk sonrası için bildirim kurulur; yeniden hazır
    /// olunca iptal edilir. Komut göndermez (LeftOpenPolicy invariant'ı).
    @MainActor
    func handleLeftOpen(state: BleConnection.State) {
        if state.isReady {
            leftOpenArmed = true
            cancelLeftOpen(reason: "bağlantı geri geldi")
            return
        }
        guard state.isDisconnected || state.isFailed, leftOpenArmed else { return }
        leftOpenArmed = false
        guard leftOpenEnabled, let telemetry = ble.telemetry else { return }
        let age = Date().timeIntervalSince(telemetry.receivedAt)
        let reasons = LeftOpenPolicy.reasons(
            locked: telemetry.isLocked,
            openDoors: telemetry.doors.filter { $0 != 0 }.count,
            doorCount: telemetry.doors.count,
            trunkAjar: telemetry.trunkAjar != 0,
            telemetryAge: age)
        guard let content = LeftOpenPolicy.content(reasons: reasons,
                                                   telemetryAge: age + LeftOpenPolicy.delay) else { return }
        NotificationPoster.post(
            NotificationPoster.Draft(identifier: LeftOpenPolicy.notificationIdentifier,
                                     title: content.title, body: content.body,
                                     timeSensitive: true,
                                     categoryIdentifier: LeftOpenPolicy.categoryIdentifier),
            using: SystemNotificationPoster(),
            delay: LeftOpenPolicy.delay)
        ble.recordDiagnostic("left_open_scheduled · \(reasons.count) neden; \(Int(LeftOpenPolicy.delay)) sn sonra bildirim")
    }

    @MainActor
    private func cancelLeftOpen(reason: String) {
        _ = Task { @MainActor [weak self] in
            let center = UNUserNotificationCenter.current()
            let requests = await center.pendingNotificationRequests()
            guard requests.contains(where: { $0.identifier == LeftOpenPolicy.notificationIdentifier }) else { return }
            center.removePendingNotificationRequests(withIdentifiers: [LeftOpenPolicy.notificationIdentifier])
            self?.ble.recordDiagnostic("left_open_cancelled · \(reason)")
        }
    }

    /// Klima durumu sunucudan okunup doğrulandığında çağrılır (ClimateViewModel).
    /// Komut gönderimi/ack burada **yazılmaz**: yalnız `climateStatus` okuması.
    @MainActor
    func noteClimateVerified(vin: String, on: Bool, at: Date = Date()) {
        climateVerified = (vin, on, at)
        publishWatchSnapshot()
    }

    /// Pano yenilemesi bulut telemetrisini saate de yazar. Eksik alan nil kalır.
    @MainActor
    func noteCloudTelemetry(_ telemetry: VehicleTelemetry, receivedAt: Date? = nil) {
        cloud.batteryPercent = telemetry.batteryPercent
        cloud.rangeKM = telemetry.rangeKM
        cloud.dataRemainingPercent = telemetry.dataRemainingPercent
        cloud.outsideTemperatureC = telemetry.outsideTemperatureC
        cloud.insideTemperatureC = telemetry.insideTemperatureC
        cloud.auxiliaryBatteryPercent = telemetry.auxiliaryBatteryPercent
        // 12 V geçmişi arka planda da biriksin (pano açılmasa bile).
        if let vin = selectedVin, !vin.isEmpty {
            AuxiliaryBatteryHistoryStore(store: UserDefaults.standard)
                .record(percent: telemetry.auxiliaryBatteryPercent, on: Date(), key: StorageKeys.auxiliaryHistory(vin))
        }
        cloud.odometerKM = telemetry.odometerKM
        cloud.chargingState = telemetry.chargingState
        cloud.tires = telemetry.tirePressureAvailable ? telemetry.tires : []
        cloud.updatedAt = telemetry.vehicleUpdatedAt ?? Date()
        if let receivedAt { cloudReceivedAt = receivedAt }
        evaluateTireLeak(tires: cloud.tires)
        evaluateColdMorning()
        recordDrivingLog(telemetry)
        if let vin = selectedVin {
            cloudStore.save(
                CloudSnapshot(
                    batteryPercent: telemetry.batteryPercent,
                    rangeKM: telemetry.rangeKM,
                    dataRemainingPercent: telemetry.dataRemainingPercent,
                    outsideTemperatureC: telemetry.outsideTemperatureC,
                    insideTemperatureC: telemetry.insideTemperatureC,
                    auxiliaryBatteryPercent: telemetry.auxiliaryBatteryPercent,
                    odometerKM: telemetry.odometerKM,
                    chargingState: telemetry.chargingState,
                    updatedAt: cloud.updatedAt ?? Date()
                ),
                for: vin
            )
        }
        updateChargingSession(telemetry)
        publishWatchSnapshot()
    }

    /// Şarj oturumu gözlemi: bulut telemetrisi her geldiğinde yüzde örneği
    /// biriktirilir; başlangıç/bitiş geçişleri kayda yazılır. Sessiz ölçüm
    /// yapılır, hiçbir komut gönderilmez.
    @MainActor
    private func updateChargingSession(_ telemetry: VehicleTelemetry) {
        guard let vin = selectedVin, !vin.isEmpty else { return }
        if vin != chargingRecordVIN {
            chargingRecord = chargingStore.load(vin: vin)
            chargingRecordVIN = vin
            chargingTarget = chargingTargetStore.load(vin: vin)
        }
        let charging = ChargingStateClassifier.isCharging(telemetry.chargingState)
        chargingRecord = ChargingSessionTracker.updated(
            chargingRecord, charging: charging,
            percent: telemetry.batteryPercent, at: Date())
        chargingStore.save(chargingRecord, vin: vin)
        chargingLive = ChargingSessionTracker.liveView(record: chargingRecord, now: Date())
        chargingHistory = chargingRecord.history
        // Eklenen menzil için oturum başındaki menzil (araç verisi) saklanır.
        let rangeKey = Self.chargingStartRangeKey(vin)
        if chargingLive?.charging == true {
            if UserDefaults.standard.object(forKey: rangeKey) == nil, let r = telemetry.rangeKM, r.isFinite {
                UserDefaults.standard.set(r, forKey: rangeKey)
            }
        } else {
            UserDefaults.standard.removeObject(forKey: rangeKey)
        }
        updateChargingActivity(charging: chargingLive?.charging == true,
                               percent: telemetry.batteryPercent,
                               updatedAt: telemetry.vehicleUpdatedAt ?? Date())
    }

    // MARK: - Şarj enerji/ücret tahmini

    static func chargingStartRangeKey(_ vin: String) -> String { "toqdas.charging.startRange.\(vin)" }

    /// Kullanıcının girdiği kWh fiyatı; hiç girilmediyse nil (ücret "—").
    static var userChargePrice: Double? {
        UserDefaults.standard.object(forKey: StorageKeys.chargePricePerKWh) as? Double
    }
    static var userChargeDCPrice: Double? {
        UserDefaults.standard.object(forKey: StorageKeys.chargePriceDCPerKWh) as? Double
    }
    static var chargeCapacity: Double {
        (UserDefaults.standard.object(forKey: StorageKeys.chargeCapacityKWh) as? Double) ?? 88.5
    }

    /// Şarj sürüyorsa tahmin; değilse nil.
    @MainActor
    func currentChargingEstimate() -> ChargingCostEstimate? {
        guard chargingLive?.charging == true, let vin = selectedVin else { return nil }
        return ChargingCostEstimate.make(
            startPercent: chargingRecord.samples.first?.percent,
            currentPercent: cloud.batteryPercent,
            targetPercent: chargingTarget,
            capacityKWh: Self.chargeCapacity,
            pricePerKWh: Self.userChargePrice,
            dcPricePerKWh: Self.userChargeDCPrice,
            ratePerMinute: chargingLive?.percentPerMinute,
            startRangeKM: UserDefaults.standard.object(forKey: Self.chargingStartRangeKey(vin)) as? Double,
            currentRangeKM: cloud.rangeKM)
    }

    /// Widget aylık satırı: Togg kaydı varsa o, yoksa geçmişten tahmin.
    @MainActor
    func monthlyChargeText(vin: String) -> String? {
        let f = DateFormatter(); f.locale = Locale(identifier: "tr_TR"); f.dateFormat = "LLLL"
        let month = f.string(from: Date()).capitalized(with: Locale(identifier: "tr_TR"))
        if let real = ChargingSpendStore(vin: vin).snapshot()?.amountTRY {
            return "\(month): \(ChargingCostEstimate.tl(real))"
        }
        let history = chargingHistory.map {
            (start: $0.startPercent, end: $0.endPercent,
             endedAt: Date(timeIntervalSince1970: $0.endedAt), rate: $0.ratePerMinute)
        }
        guard let e = ChargingCostEstimate.monthEstimate(history: history, capacityKWh: Self.chargeCapacity,
                                                         pricePerKWh: Self.userChargePrice,
                                                         dcPricePerKWh: Self.userChargeDCPrice) else { return nil }
        return "\(month): ≈ \(ChargingCostEstimate.tl(e.costTRY)) · \(e.sessions) şarj"
    }

    // MARK: - Şarj canlı etkinliği (#10)

    /// Şarj başlayınca kilit ekranı / Dynamic Island kartı açılır, her yeni
    /// veride güncellenir, şarj bitince kapanır. APNs yok: kart yalnız
    /// uygulama uyandığında güncellenir; 15 dk sonra iOS eski gösterir.
    @MainActor
    private func updateChargingActivity(charging: Bool, percent: Double?, updatedAt: Date) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        var state = ChargingActivityState.make(percent: percent, target: chargingTarget,
                                               ratePerMinute: chargingLive?.percentPerMinute,
                                               updatedAt: updatedAt)
        if let estimate = currentChargingEstimate() {
            state?.added = estimate.addedText
            state?.remaining = estimate.remainingText(target: chargingTarget)
            state?.power = estimate.powerText
        }
        let current = Activity<ChargingActivityAttributes>.activities.first
        let action = ChargingActivityAction.decide(charging: charging, hasState: state != nil,
                                                   hasActivity: current != nil)
        switch action {
        case .start:
            guard let state else { return }
            let name = selectedVehicle?.title ?? "Araç"
            do {
                _ = try Activity.request(
                    attributes: ChargingActivityAttributes(vehicleName: name),
                    content: ActivityContent(state: state, staleDate: state.staleDate()))
                ble.recordDiagnostic("charging_activity · başlatıldı")
            } catch {
                ble.recordDiagnostic("charging_activity · başlatılamadı")
            }
        case .update:
            guard let state else { return }
            let content = ActivityContent(state: state, staleDate: state.staleDate())
            // Activity nesnesi görevler arası aktarılmaz (Swift 6); görevde yeniden alınır.
            Task {
                for activity in Activity<ChargingActivityAttributes>.activities {
                    await activity.update(content)
                }
            }
        case .end:
            let final = state.map { ActivityContent(state: $0, staleDate: nil) }
            Task {
                for activity in Activity<ChargingActivityAttributes>.activities {
                    await activity.end(final, dismissalPolicy: .default)
                }
            }
            ble.recordDiagnostic("charging_activity · bitti")
        case .none:
            return
        }
    }

    /// Seçili VIN değiştiğinde kök bulut durumu sıfır; eski aracın değerleri
    /// yeni araca karışmasın. Kullanılabilir son kayıt varsa yaşının görünmesi
    /// yeterlidir.
    private func applySelectionChange() {
        cloud.clear()
        chargingRecord = .empty
        chargingRecordVIN = selectedVin ?? ""
        // Geçmiş hemen tazelenir; eski aracın oturumları yeni araca karışmasın.
        chargingHistory = (selectedVin.map { chargingStore.load(vin: $0) } ?? .empty).history
        chargingTarget = selectedVin.flatMap { chargingTargetStore.load(vin: $0) }
        if let vin = selectedVin, let cached = cloudStore.snapshot(for: vin) {
            cloud.batteryPercent = cached.batteryPercent
            cloud.rangeKM = cached.rangeKM
            cloud.dataRemainingPercent = cached.dataRemainingPercent
            cloud.outsideTemperatureC = cached.outsideTemperatureC
            cloud.auxiliaryBatteryPercent = cached.auxiliaryBatteryPercent
            cloud.odometerKM = cached.odometerKM
            cloud.chargingState = cached.chargingState
            cloud.updatedAt = cached.updatedAt
        }
    }

    private func refreshCloudIfStale() {
        guard signedIn, let vin = selectedVin,
              let vehicle = vehicles.first(where: { $0.vin == vin }) else { return }
        if let updatedAt = cloud.updatedAt, Date().timeIntervalSince(updatedAt) < 120 { return }
        guard cloud.fetchTask == nil else { return }
        cloud.fetchTask = Task { [weak self] in
            defer { Task { @MainActor in self?.cloud.fetchTask = nil } }
            guard let self else { return }
            do {
                let response = try await self.api.details(for: vehicle)
                let parsed = try VehicleTelemetry(data: Data(response.utf8))
                self.noteCloudTelemetry(parsed, receivedAt: Date())
            } catch {
                return
            }
        }
    }

    /// Saat yenilemesini araçtan gelen yeni BLE paketiyle tamamlar.
    @MainActor
    private func refreshVehicleTelemetryForWatch() async {
        guard ble.state.isReady else {
            link.handleForeground()
            link.startIfDesired()
            return
        }
        let previousReceivedAt = ble.telemetry?.receivedAt
        guard ble.requestFreshTelemetry() else { return }
        for _ in 0..<12 {
            try? await Task.sleep(nanoseconds: 250_000_000)
            if ble.telemetry?.receivedAt != previousReceivedAt { return }
        }
        ble.recordDiagnostic("telemetry_refresh_timeout · araçtan yeni paket gelmedi")
    }

    /// Saatten gelen yenileme isteği önbellek yaşını beklemez.
    /// İstek tamamlandıktan sonra aynı değerler dönse bile snapshot zorla gönderilir.
    @MainActor
    private func refreshCloudNowForWatch() async {
        guard signedIn, selectedVin != nil else {
            publishWatchSnapshot(force: true)
            return
        }

        cloud.updatedAt = nil
        refreshCloudIfStale()

        if let fetchTask = cloud.fetchTask {
            await fetchTask.value
        }

        publishWatchSnapshot(force: true)
    }

    var selectedVehicle: Vehicle? {
        vehicles.first { $0.vin == selectedVin } ?? vehicles.first
    }

    func select(_ vehicle: Vehicle) {
        guard selectedVin != vehicle.vin else {
            preferences.selectedVin = vehicle.vin
            link.configure(vin: vehicle.vin, isShared: vehicle.isShared)
            return
        }
        selectedVin = vehicle.vin
        preferences.selectedVin = vehicle.vin
        applySelectionChange()
        link.configure(vin: vehicle.vin, isShared: vehicle.isShared)
    }

    func refresh() async {
        guard signedIn, !busy else { return }
        busy = true
        facingError = nil
        defer { busy = false }
        do { try await load() }
        catch { self.facingError = .from(error) }
    }

    func logout() {
        do { try api.logout() }
        catch { self.facingError = .from(error) }
        // Oturum kapandığında önbellek de VIN bazlı temizlenmezse sonraki
        // kullanıcının panosuna bu hesabın son değerleri sızardı.
        if let vin = selectedVin { cloudStore.clear(for: vin) }
        cloud.clear()
        vehicles = []
        signedIn = false
        watch.publish(names: [])
        publishWidgetSnapshot()
    }

    // MARK: - Saat köprüsü

    /// Saatten gelen kilit isteğini doğrular ve BLE komutuna çevirir.
    /// Saat "kilitlendi" mesajı almaz; onay yalnızca imzalı telemetriden gelir.
    private func handleWatchCommand(_ request: WatchCommandRequest,
                                    reply: @escaping (WatchCommandResult) -> Void) {
        let now = Date().timeIntervalSince1970
        ble.recordDiagnostic("watch_command · \(request.action) isteği saatten alındı")
        func reject(_ message: String) {
            ble.recordDiagnostic("watch_command_rejected · \(request.action): \(message)")
            reply(WatchCommandResult(id: request.id, status: "rejected", message: message, at: now))
        }
        guard !request.isExpired,
              request.createdAt <= now + 1,
              now - request.createdAt <= WatchCommandPolicy.maxLifetime,
              request.expiresAt >= request.createdAt,
              request.expiresAt - request.createdAt <= WatchCommandPolicy.maxLifetime else {
            return reject("İstek zaman aşımına uğradı veya geçersiz; yeniden deneyin.")
        }
        guard request.vin == selectedVin else {
            return reject("Seçili araç eşleşmiyor.")
        }
        // Yakınlık otomasyonu araç komutu değildir: BLE şartı istenmez,
        // yalnız VIN + istek ömrü (yukarıda) kontrol edilir.
        if let automation = WatchProximityAutomationAction.parse(request.action) {
            guard let toggle = proximityToggleHandler else {
                return reply(WatchCommandResult(id: request.id, status: "unavailable",
                                                message: "Pano hazır değil; uygulamayı açıp tekrar deneyin.",
                                                at: now))
            }
            guard toggle(automation == .enable) else {
                return reply(WatchCommandResult(id: request.id, status: "rejected",
                                                message: "Otomasyon değiştirilemedi; uygulamada yakın/uzak kalibrasyonunu kontrol edin.",
                                                at: now))
            }
            reply(WatchCommandResult(id: request.id, status: "forwarded",
                                     message: automation.resultText,
                                     at: now))
            publishWatchSnapshot()
            return
        }

        if request.action == "climateOn"
            || request.action == "climateOff"
            || request.action == "climateSet" {
            let desired = request.action != "climateOff"
            let vin = request.vin
            Task { @MainActor in
                let settings = ClimateSettings(store: UserDefaults.standard)
                let requestedTemperature = request.temperature
                    .flatMap { (16...30).contains($0) ? $0 : nil }
                guard request.action != "climateSet" || requestedTemperature != nil else {
                    reply(WatchCommandResult(id: request.id, status: "rejected",
                                             message: "Klima derecesi 16–30°C arasında olmalı.",
                                             at: Date().timeIntervalSince1970))
                    return
                }
                let targetTemperature = requestedTemperature
                    ?? settings.lastTargetTemperature(vin: vin)
                        .flatMap { (16...30).contains($0) ? $0 : nil }
                    ?? 22.0
                if let requestedTemperature {
                    settings.saveLastTargetTemperature(requestedTemperature, vin: vin)
                    settings.setTarget(requestedTemperature, vin: vin)
                }
                let actionLabel = request.action == "climateSet"
                    ? "Klima derece"
                    : (desired ? "Klima açma" : "Klima kapatma")
                do {
                    ble.recordDiagnostic("watch_command · \(actionLabel) uzaktan kontrol servisine gönderiliyor")
                    let result = try await api.setClimate(
                        vin: vin,
                        active: desired,
                        temperature: targetTemperature
                    )
                    guard result.status == "COMPLETED" else {
                        let status = result.status.isEmpty ? "YANITSIZ" : result.status
                        let code = result.code.isEmpty ? "" : " · \(result.code)"
                        let message = "Klima komutu \(status)\(code)"
                        ble.recordDiagnostic("watch_command_rejected · \(message)")
                        reply(WatchCommandResult(id: request.id, status: "rejected",
                                                 message: message,
                                                 at: Date().timeIntervalSince1970))
                        return
                    }

                    do {
                        let confirmed = try await api.climateStatus(vin: vin)
                        noteClimateVerified(vin: vin, on: confirmed.active)
                        VehicleCommandStatusStore.save(
                            VehicleCommandStatus(
                                actionLabel: actionLabel,
                                sentAt: Date(),
                                verified: confirmed.active == desired
                            )
                        )
                        let message: String
                        if request.action == "climateSet" {
                            message = confirmed.active
                                ? "Klima \(Int(targetTemperature.rounded()))°C olarak ayarlandı; araç durumu doğrulandı."
                                : "Derece komutu iletildi; klima kapalı olduğu için doğrulanamadı."
                        } else {
                            message = confirmed.active == desired
                                ? (desired
                                    ? "Klima \(Int(targetTemperature.rounded()))°C açıldı; araç durumu doğrulandı."
                                    : "Klima kapatıldı; araç durumu doğrulandı.")
                                : "Klima komutu iletildi; araç farklı durum bildirdi."
                        }
                        ble.recordDiagnostic("watch_command_forwarded · klima sonucu doğrulandı")
                        reply(WatchCommandResult(id: request.id, status: "forwarded",
                                                 message: message,
                                                 at: Date().timeIntervalSince1970))
                        publishWatchSnapshot()
                    } catch {
                        VehicleCommandStatusStore.save(
                            VehicleCommandStatus(
                                actionLabel: actionLabel,
                                sentAt: Date(),
                                verified: nil
                            )
                        )
                        let message = "Klima komutu iletildi; araç durumu doğrulanamadı."
                        ble.recordDiagnostic("watch_command_forwarded · klima doğrulama başarısız")
                        reply(WatchCommandResult(id: request.id, status: "forwarded",
                                                 message: message,
                                                 at: Date().timeIntervalSince1970))
                        publishWatchSnapshot()
                    }
                } catch is CancellationError {
                    return
                } catch {
                    let message = "Klima komutu gönderilemedi: \(error.localizedDescription)"
                    ble.recordDiagnostic("watch_command_rejected · \(message)")
                    reply(WatchCommandResult(id: request.id, status: "rejected",
                                             message: message,
                                             at: Date().timeIntervalSince1970))
                }
            }
            return
        }

        let labels: [String: String] = ["lock": "Kilit", "unlock": "Açma",
                                       "trunkOpen": "Bagaj açma", "trunkClose": "Bagaj kapama",
                                       "windowsOpen": "Cam açma", "windowsClose": "Cam kapama"]
        guard let label = labels[request.action] else {
            return reject("Bagaj/cam komutları Watch'tan doğrulanana kadar kapalı.")
        }
        Task { @MainActor in
            // Komut gelmeden önce araçtan yeni telemetriyi bekle; eski veriyle
            // komut denemesi yapılmasın.
            await refreshVehicleTelemetryForWatch()

            // Kapı kontrolü bilerek `sendCommand`a bırakıldı: oradaki tipli ret
            // nedeni gerçek sebebi söyler (bağlantı yok / telemetri yok / eski /
            // kilit durumu bilinmiyor).
            let accepted: Bool
        switch request.action {
        case "lock": ble.nextCommandSource = "saat"; accepted = ble.lock()
        case "unlock": ble.nextCommandSource = "saat"; accepted = ble.unlock()
        case "trunkOpen": accepted = ble.trunkOpen()
        case "trunkClose": accepted = ble.trunkClose()
        case "windowsOpen": accepted = ble.windowsOpen()
        case "windowsClose": accepted = ble.windowsClose()
        default: accepted = false
        }
        guard accepted else {
            return reject(ble.lastEvent.isEmpty ? "Komut BLE katmanında reddedildi." : ble.lastEvent)
        }
        if request.action == "lock" || request.action == "unlock" {
            AutomaticCommandLedger.shared.note(source: .manual, action: request.action,
                                               vin: selectedVin ?? ble.vin)
        }
        // Saatten gönderilen komut da widget/saat "son komut" kaydına yazılır;
        // aksi halde doğrulama sonucu (imzalı telemetri) kayıtla eşleşmez ve
        // saatte "aracın kilitlendiğini görememe" olur. Etiketler widget
        // kaydındaki adlarla aynı: markVerified yön eşleşmesi bunlara bakar.
        let storeLabels: [String: String] = ["lock": "Kilitleme", "unlock": "Kilit açma",
                                             "trunkOpen": "Bagaj açma", "trunkClose": "Bagaj kapatma",
                                             "windowsOpen": "Cam açma", "windowsClose": "Cam kapatma"]
        VehicleCommandStatusStore.save(
            VehicleCommandStatus(actionLabel: storeLabels[request.action] ?? label,
                                 sentAt: Date(),
                                 verified: nil)
        )
        ble.recordDiagnostic("watch_command_forwarded · \(request.action) isteği BLE katmanına verildi")
        reply(WatchCommandResult(id: request.id, status: "forwarded",
                                 message: "\(label) isteği araca iletildi; taze telemetriyle doğrulama bekleniyor.",
                                 at: now))
        publishWatchSnapshot()
        }
    }

    @MainActor
    /// Kısayol / URL komutu. Kilit açma sahip doğrulamasından geçmeden gönderilmez:
    /// URL şeması herhangi bir uygulamadan açılabildiği için sesli komut yolundaki
    /// Face ID kuralı burada da uygulanır.
    func handleShortcutCommand(_ action: ShortcutAction) {
        guard action == .unlock else {
            performShortcutCommand(action)
            return
        }
        Task { @MainActor in
            guard await OwnerAuthentication.authenticate(
                reason: "Kısayolla kapı kilidini açmak için kimliğini doğrula."
            ) else {
                facingError = UserFacingError(
                    kind: .unknown,
                    title: "Kilit açma iptal edildi",
                    message: "Kimlik doğrulanmadığı için komut gönderilmedi.",
                    recovery: "Kısayolu tekrar çalıştırıp Face ID ya da cihaz parolasıyla doğrulayın.",
                    isRetryable: true
                )
                return
            }
            performShortcutCommand(action)
        }
    }

    private func performShortcutCommand(_ action: ShortcutAction) {
        // Kısayol sessizce başarısız olmasın: reddedilme nedenini göster.
        guard selectedVehicle != nil else {
            facingError = UserFacingError(
                kind: .unknown,
                title: "Araç seçili değil",
                message: "Kısayol için önce uygulamada bir araç seçin.",
                recovery: "Toqdas'ı açıp garajdan aracınızı seçin.",
                isRetryable: true
            )
            return
        }
        let sent: Bool
        switch action {
        case .lock: ble.nextCommandSource = "kısayol"; sent = ble.lock()
        case .unlock: ble.nextCommandSource = "kısayol"; sent = ble.unlock()
        case .trunkOpen: sent = ble.trunkOpen()
        case .trunkClose: sent = ble.trunkClose()
        }
        print("[SHORTCUT] action=\(action.rawValue) sent=\(sent) ready=\(ble.state.isReady)")
        if !sent {
            facingError = UserFacingError(
                kind: .bleNotReady,
                title: "\(action.title) gönderilemedi",
                message: ble.lastEvent,
                recovery: "Uygulamayı açık tutup “Komut hazır” olmasını bekleyin, sonra kısayolu tekrar çalıştırın.",
                isRetryable: true
            )
        } else {
            facingError = nil
            if action == .lock || action == .unlock {
                AutomaticCommandLedger.shared.note(source: .manual,
                                                   action: action == .lock ? "lock" : "unlock",
                                                   vin: selectedVin ?? ble.vin)
            }
            VehicleCommandStatusStore.save(
                VehicleCommandStatus(actionLabel: action.statusLabel, sentAt: Date(), verified: nil)
            )
        }
    }

    /// Komut durumu değiştiğinde tek yayın noktası: saat snapshot'ı ve widget
    /// birlikte tazelenir. Widget "son komut" satırını doğrudan depodan okur;
    /// bu yüzden yenileme zorlanır (60 sn tabanı `WidgetRefreshPolicy`de).
    func publishCommandStatusChange() {
        publishWatchSnapshot()
        requestWidgetReload(contentChanged: true)
    }

    // MARK: - Park hatırlatıcısı (NF-16)

    @Published var parkReminderEnabled: Bool =
        UserDefaults.standard.object(forKey: StorageKeys.parkReminderEnabled) as? Bool ?? true {
        didSet { UserDefaults.standard.set(parkReminderEnabled, forKey: StorageKeys.parkReminderEnabled) }
    }

    @Published var parkReminderHours: Int = {
        let raw = UserDefaults.standard.integer(forKey: StorageKeys.parkReminderHours)
        return ParkReminderPolicy.clampedHours(raw == 0 ? ParkReminderPolicy.defaultHours : raw)
    }() {
        didSet { UserDefaults.standard.set(ParkReminderPolicy.clampedHours(parkReminderHours), forKey: StorageKeys.parkReminderHours) }
    }

    private var parkReminderSessionKey: String {
        "toqdas.parkreminder.session.\(selectedVin ?? "")"
    }

    private var parkReminderIdentifier: String {
        "toqdas.parkreminder.\(selectedVin ?? "")"
    }

    /// Park halindeyse (kilitli + şarj yok + standby) ve bu oturum için daha
    /// önce bildirim planlanmadıysa, seçilen süre sonra yerel bildirim planla.
    /// Park bittiğinde planlanan bildirimi iptal et.
    func evaluateParkReminder() {
        guard parkReminderEnabled, let vin = selectedVin, !vin.isEmpty else { return }
        guard let telemetry = ble.telemetry, let isLocked = telemetry.isLocked else { return }
        let charging = chargingLive?.charging == true
        let parked = ParkReminderPolicy.isParked(locked: isLocked, charging: charging, powerState: telemetry.powerState)
        guard parked else {
            cancelParkReminder()
            return
        }
        let sessionStart = telemetry.receivedAt
        let stored = UserDefaults.standard.double(forKey: parkReminderSessionKey)
        guard stored != sessionStart.timeIntervalSince1970 else { return } // zaten planlandı

        // İzin iste (ilk seferde); reddedilirse sessizce çık.
        _ = Task { @MainActor [weak self] in
            guard let self else { return }
            let center = UNUserNotificationCenter.current()
            let settings = await center.notificationSettings()
            var authorized = settings.authorizationStatus == .authorized
                || settings.authorizationStatus == .provisional
                || settings.authorizationStatus == .ephemeral

            if settings.authorizationStatus == .notDetermined {
                authorized = (try? await center.requestAuthorization(options: [.alert, .sound])) == true
            }
            guard authorized else { return }

            let hours = self.parkReminderHours
            let content = UNMutableNotificationContent()
            content.title = "Park hatırlatıcısı"
            content.body = "Araç \(hours) saattir park halinde. 12 V aküyü ve şarj durumunu kontrol edin."
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(hours) * 3600, repeats: false)
            let request = UNNotificationRequest(identifier: self.parkReminderIdentifier, content: content, trigger: trigger)

            do {
                try await center.add(request)
                UserDefaults.standard.set(sessionStart.timeIntervalSince1970, forKey: self.parkReminderSessionKey)
            } catch {
                self.ble.recordDiagnostic("park_reminder_schedule_failed · \(error.localizedDescription)")
            }
        }
    }

    private func cancelParkReminder() {
        guard let vin = selectedVin, !vin.isEmpty else { return }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [parkReminderIdentifier])
        UserDefaults.standard.removeObject(forKey: parkReminderSessionKey)
    }

    func publishWatchSnapshot(force: Bool = false) {
        publishWidgetSnapshot()
        guard let vin = selectedVin,
              let vehicle = vehicles.first(where: { $0.vin == vin }) else { return }
        // Son komut sonucu (widget kuralı): 24 saatten eski kayıt gösterilmez.
        let commandStatus = VehicleCommandStatusStore.load()
        let lastCommandText: String?
        if let status = commandStatus, !status.isStale {
            let noteText = status.note.map { " · \($0)" } ?? ""
            lastCommandText = "\(status.actionLabel) · \(status.verificationText)\(noteText) · "
                + TurkishFormat.date(status.sentAt, format: "HH:mm")
        } else {
            lastCommandText = nil
        }
        let telemetry = ble.telemetry
        let age = telemetry.map { Date().timeIntervalSince($0.receivedAt) }
        let tire = watchLowestTire()
        let maintenance = watchNextMaintenance(vin: vin)
        let climate = climateVerified.flatMap { $0.vin == vin ? (on: $0.on, at: $0.at) : nil }
        let proximitySettings = ProximitySettings(store: UserDefaults.standard)
        let proximityCalibrated = proximitySettings.nearSample(vin: vin) != nil
            && proximitySettings.farSample(vin: vin) != nil
        publishSnapshotIfChanged(WatchSnapshot(
            vin: vin,
            vehicleName: vehicle.title,
            locked: telemetry?.isLocked,
            doorCount: telemetry?.doors.count ?? 0,
            openDoors: telemetry?.doors.filter { $0 != 0 }.count ?? 0,
            trunkAjar: telemetry.map { $0.trunkAjar != 0 },
            powerState: telemetry?.powerState,
            ready: ble.state.isReady,
            bleState: ble.state.description,
            updatedAt: Date().timeIntervalSince1970,
            cloudReceivedAt: cloudReceivedAt?.timeIntervalSince1970,
            telemetryAge: age,
            batteryPercent: cloud.batteryPercent,
            rangeKM: cloud.rangeKM,
            outsideTemperatureC: cloud.outsideTemperatureC,
            insideTemperatureC: cloud.insideTemperatureC,
            auxiliaryBatteryPercent: cloud.auxiliaryBatteryPercent,
            odometerKM: cloud.odometerKM,
            chargingState: cloud.chargingState,
            proximityEnabled: preferences.proximityEnabled(for: vin),
            proximityCalibrated: proximityCalibrated,
            recovering: link.silentRecovery,
            lastCommandText: lastCommandText,
            lastSeenText: watchLastSeenText(vin: vin),
            sessionQualityText: watchSessionQualityText(),
            chargingActive: chargingLive?.charging,
            chargingTargetPercent: chargingTarget,
            chargingStartedAt: chargingLive?.startedAt,
            chargingRatePerMinute: chargingLive?.percentPerMinute,
            tireMinPSI: tire?.psi,
            tireMinPosition: tire?.position,
            tireMinSeverity: tire?.severity,
            maintenanceTitle: maintenance?.title,
            maintenanceDueKM: maintenance?.dueKm,
            climateOn: climate?.on,
            climateStatusAt: climate?.at.timeIntervalSince1970
        ), force: force)
        refreshCloudIfStale()
    }

    /// En düşük ölçülü lastik + kullanıcı eşiğine göre düzey. Ölçüm yoksa nil
    /// (saat "—" gösterir; 0 PSI yazılmaz).
    private func watchLowestTire() -> (psi: Double, position: String, severity: String?)? {
        let measured = cloud.tires.filter { ($0.pressurePSI ?? 0) > 0 && ($0.pressurePSI ?? 0).isFinite }
        guard let lowest = measured.min(by: { ($0.pressurePSI ?? 0) < ($1.pressurePSI ?? 0) }),
              let psi = lowest.pressurePSI else { return nil }
        let severity: String?
        switch TirePressureSettings().policy.severity(for: lowest) {
        case .critical: severity = "critical"
        case .low: severity = "low"
        case nil: severity = nil
        }
        return (psi, lowest.position.title, severity)
    }

    /// En yakın bitmemiş bakım (hedef km en küçük). Yoksa nil.
    private func watchNextMaintenance(vin: String) -> MaintenanceItem? {
        MaintenanceStore(vin: vin).items.filter { !$0.done }.min(by: { $0.dueKm < $1.dueKm })
    }

    /// "Son görülme": BLE telemetrisi ile son bilinen bulut anlık
    /// görüntüsünün en yenisinin göreceli metni. Hiç veri yoksa nil
    /// (saat "—" gösterir; asla "0 dakika önce" yazılmaz).
    private func watchLastSeenText(vin: String) -> String? {
        let cloudAt = cloudStore.snapshot(for: vin)?.updatedAt
        guard let lastSeen = LastSeenSummary.make(ble: ble.telemetry?.receivedAt,
                                                  cloud: cloudAt) else { return nil }
        return "\(lastSeen.relativeText) · \(lastSeen.sourceText)"
    }

    /// Son BLE oturum kalitesinin saatte tek satır özeti ("8 oturum ·
    /// 2 zayıf · ort −93 dBm"). Kayıt yoksa nil; ortalama RSSI yoksa
    /// "—" kalır (0 yazılmaz).
    private func watchSessionQualityText() -> String? {
        let summary = BleSessionQualitySummary.make(sessions: BleSessionQualityStore().load())
        guard summary.count > 0 else { return nil }
        var parts = ["\(summary.count) oturum", "\(summary.weakSessions) zayıf"]
        parts.append(summary.averageRSSI.map { "ort \(Int($0.rounded())) dBm" } ?? "ort — dBm")
        return parts.joined(separator: " · ")
    }

    /// Saat darboğazı: değer değişmedikçe/minimum aralık dolmadan
    /// application context yazılmaz (saat pili). Önemli alan değişimi
    /// (bağlantı durumu, komut sonucu) hemen geçer.
    private func publishSnapshotIfChanged(_ snapshot: WatchSnapshot, force: Bool = false) {
        // Saat uygulaması açıkken (canlı kanal) kısma 5 sn, kapalıyken 30 sn (W6).
        let allowed = watchSnapshotThrottle.shouldSend(
            now: Date(),
            fingerprint: snapshot.displayFingerprint,
            importantFingerprint: snapshot.importantFingerprint,
            minimumInterval: WatchLiveSyncPolicy.minimumInterval(liveChannel: watch.isLiveChannel)
        )
        guard allowed || force else { return }
        watch.publish(snapshot: snapshot)
    }

    /// Widget'e yalnızca gösterim için araç adı ve telemetri özeti yazar.
    /// Kimlik bilgileri ve dijital anahtar verileri App Group'a aktarılmaz.
    private func publishWidgetSnapshot() {
        guard let vin = selectedVin,
              let vehicle = vehicles.first(where: { $0.vin == vin }) else {
            let hadSnapshot = VehicleWidgetSnapshotStore.load() != nil
            VehicleWidgetSnapshotStore.clear()
            if hadSnapshot { requestWidgetReload(contentChanged: true) }
            return
        }

        let previous = VehicleWidgetSnapshotStore.load()
        // Son 7 günün 12 V değeri (VIN'siz gösterim dizisi; eksik gün nil).
        let auxiliaryHistory = AuxiliaryBatteryHistoryStore(store: UserDefaults.standard)
            .load(key: StorageKeys.auxiliaryHistory(vin))
            .numericValues(count: 7, today: Date())
        var snapshot = VehicleWidgetSnapshot(
            vehicleName: vehicle.title,
            plate: vehicle.plate,
            locked: ble.telemetry?.isLocked,
            batteryPercent: cloud.batteryPercent,
            rangeKM: cloud.rangeKM,
            monthlyChargeSpendTRY: ChargingSpendStore(vin: vin).snapshot()?.amountTRY,
            bleReady: ble.state.isReady,
            bleUpdatedAt: ble.telemetry?.receivedAt,
            cloudUpdatedAt: cloud.updatedAt,
            cloudReceivedAt: cloudReceivedAt,
            savedAt: Date(),
            odometerKM: cloud.odometerKM,
            outsideTemperatureC: cloud.outsideTemperatureC,
            insideTemperatureC: cloud.insideTemperatureC,
            auxiliaryBatteryPercent: cloud.auxiliaryBatteryPercent,
            vehicleCount: vehicles.count,
            auxiliaryHistoryPercents: auxiliaryHistory,
            chargingActive: chargingLive?.charging == true
        )
        if let estimate = currentChargingEstimate() {
            snapshot.chargingAdded = estimate.addedText
            snapshot.chargingRemaining = estimate.remainingText(target: chargingTarget)
            snapshot.chargingPower = estimate.powerText
        }
        snapshot.monthlyChargeText = monthlyChargeText(vin: vin)
        let chargingStateChanged = previous?.chargingActive != snapshot.chargingActive
        VehicleWidgetSnapshotStore.save(snapshot)
        requestWidgetReload(
            contentChanged: Self.widgetContentChanged(previous: previous, current: snapshot),
            force: chargingStateChanged
        )
    }

    /// Widget'ta görünen alanlar değişti mi? `savedAt`/`cloudUpdatedAt` her
    /// yoklamada değiştiği için karşılaştırmaya dahil edilmez.
    static func widgetContentChanged(previous: VehicleWidgetSnapshot?, current: VehicleWidgetSnapshot?) -> Bool {
        guard let previous, let current else { return true }
        return previous.vehicleName != current.vehicleName
            || previous.plate != current.plate
            || previous.locked != current.locked
            || previous.auxiliaryBatteryPercent != current.auxiliaryBatteryPercent
            || previous.batteryPercent != current.batteryPercent
            || previous.rangeKM != current.rangeKM
            || previous.monthlyChargeSpendTRY != current.monthlyChargeSpendTRY
            || previous.chargingAdded != current.chargingAdded
            || previous.chargingRemaining != current.chargingRemaining
            || previous.monthlyChargeText != current.monthlyChargeText
            || previous.bleReady != current.bleReady
            || previous.odometerKM != current.odometerKM
            || previous.outsideTemperatureC != current.outsideTemperatureC
            || previous.insideTemperatureC != current.insideTemperatureC
            || previous.vehicleCount != current.vehicleCount
            || previous.auxiliaryHistoryPercents != current.auxiliaryHistoryPercents
    }

    /// Bulut telemetrisi özeti. GarageModel'den ayrılarak sorumluluk bölündü.
    final class CloudTelemetryStore {
        var batteryPercent: Double?
        var rangeKM: Double?
        var dataRemainingPercent: Double?
        var outsideTemperatureC: Double?
        var insideTemperatureC: Double?
        var auxiliaryBatteryPercent: Double?
        var odometerKM: Double?
        var chargingState: String?
        /// Bulutun son lastik okuması (saat komplikasyonu için en düşüğü).
        var tires: [TireReading] = []
        var updatedAt: Date?
        var fetchTask: Task<Void, Never>?

        func clear() {
            batteryPercent = nil
            rangeKM = nil
            outsideTemperatureC = nil
            insideTemperatureC = nil
            auxiliaryBatteryPercent = nil
            odometerKM = nil
            chargingState = nil
            tires = []
            updatedAt = nil
        }
    }

    /// WidgetKit yenilemelerini uygulama içi BLE telemetrisinden daha seyrek
    /// ister; iOS yine de kendi pil/yenileme politikasını uygular.
    private func requestWidgetReload(contentChanged: Bool, force: Bool = false) {
        let now = Date()
        guard force || WidgetRefreshPolicy.shouldReload(
            isFirstPublish: lastWidgetReloadAt == .distantPast,
            contentChanged: contentChanged,
            lastReloadAt: lastWidgetReloadAt == .distantPast ? nil : lastWidgetReloadAt,
            now: now
        ) else { return }
        lastWidgetReloadAt = now
        WidgetCenter.shared.reloadTimelines(ofKind: VehicleWidgetSnapshot.widgetKind)
    }
}

@main
struct ToqdasApp: App {
    /// Tembel `@StateObject` DEĞİL: iOS uygulamayı ekransız arka planda
    /// uyandırdığında (saatten `sendMessage`, BLE state restoration) SwiftUI
    /// arayüzü kurmaz; `@StateObject` hiç oluşmaz → WCSession etkinleşmez,
    /// CBCentralManager restore kimliğiyle yaratılmaz. Cihaz kanıtı
    /// (2026-12-11): saatin 18 canlı isteğine 0 yanıt, 0 hata. Model
    /// `App.init` içinde, arayüzden bağımsız ve tek örnek olarak kurulur.
    @ObservedObject private var model: GarageModel

    init() {
        _model = ObservedObject(wrappedValue: GarageModel.shared)
        // Ön planda da bildirim banner'ı gösterilsin (ör. "Klima açıldı").
        UNUserNotificationCenter.current().delegate = AppNotificationDelegate.shared
        AppNotificationDelegate.registerCategories()
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-seedCertificate"),
           arguments.indices.contains(index + 1) {
            CertificateCache.seed(base64: arguments[index + 1])
        }
    }

    var body: some Scene {
        WindowGroup { GarageView(model: model).environmentObject(model.ble)
            .environment(\.locale, TurkishFormat.locale)
            .onOpenURL { url in
                guard let action = ShortcutLink.action(from: url) else { return }
                // Widget düğmesi ve Siri kısayolu aynı bağlantıyı açar. Komut
                // doğrudan gönderilmez: onay kapısı (proje kuralı; widget
                // salt okunur, komutu uygulama onayla gönderir).
                model.pendingShortcutCommand = action
            }
            .confirmationDialog(
                model.pendingShortcutCommand.map { "\($0.title)?" } ?? "",
                isPresented: Binding(
                    get: { model.pendingShortcutCommand != nil },
                    set: { if !$0 { model.pendingShortcutCommand = nil } }),
                titleVisibility: .visible
            ) {
                if let action = model.pendingShortcutCommand {
                    Button("Gönder") {
                        model.pendingShortcutCommand = nil
                        model.handleShortcutCommand(action)
                    }
                    Button("Vazgeç", role: .cancel) { model.pendingShortcutCommand = nil }
                }
            } message: {
                Text("Komut araca imzalı gönderilir; sonuç imzalı telemetriyle doğrulanır.")
            } }
    }
}

struct GarageView: View {
    @ObservedObject var model: GarageModel
    @AppStorage(StorageKeys.theme) private var themeName = ToggThemeStyle.togg.rawValue

    var body: some View {
        NavigationStack {
            Group {
                if !model.signedIn {
                    LoginView(model: model)
                } else if let vehicle = model.selectedVehicle {
                    DashboardView(model: model, vehicle: vehicle).id(vehicle.vin)
                } else {
                    emptyGarage
                }
            }
            .background((ToggThemeStyle(rawValue: themeName)?.backgroundColor ?? ToggTheme.background).ignoresSafeArea())
            .task {
                appLog("[APP] garage signedIn=\(model.signedIn) vehicles=\(model.vehicles.count) vin=…\(model.selectedVin?.suffix(4) ?? "yok")")
                if model.signedIn && model.vehicles.isEmpty { await model.refresh() }
                appLog("[APP] after refresh vehicles=\(model.vehicles.count) vin=…\(model.selectedVin?.suffix(4) ?? "yok") error=\(model.facingError?.title ?? "yok")")
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("-e2e") {
                    await E2EHarness.run(model: model)
                }
                #endif
            }
        }
        // Oturum değişiminde Ayarlar/alt sayfa geçmişinin eski kullanıcı
        // yüzeyini göstermemesi için NavigationStack baştan kurulur.
        .id(model.signedIn)
        .preferredColorScheme(.dark)
        .tint(ToggTheme.teal)
        // Tip ölçeği (ToggTheme.text) Dynamic Type'a uyumlu; kart düzgünü
        // çok adımlı erişilebilirlik büyümelerinde taşar — standart adımlar
        // desteklenir, ötesi sınırlanır (VoiceOver etiketleri telafi eder).
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private var emptyGarage: some View {
        ZStack {
            ToggTheme.background.ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "car.side.fill")
                    .font(ToggTheme.text(.display)).foregroundStyle(ToggTheme.teal)
                Text("Araç listesi boş")
                    .font(.title3.bold()).foregroundStyle(.white)
                Text("Araçlarınız yüklendiğinde burada görünecek.")
                    .font(.footnote).foregroundStyle(ToggTheme.muted)
                Button("Yenile") { Task { await model.refresh() } }
                    .buttonStyle(.borderedProminent).disabled(model.busy)
                if model.busy { ProgressView().tint(ToggTheme.teal) }
                if let facingError = model.facingError {
                    ErrorBanner(error: facingError, onRetry: { Task { await model.refresh() } },
                                onDismiss: { model.facingError = nil })
                }
            }
            .padding(24)
        }
    }
}

struct VehicleDetail: View {
    let vehicle: Vehicle
    let api: ToggAPI
    @State private var result = ""
    @State private var telemetry: VehicleTelemetry?
    @State private var receivedAt: Date?
    @State private var facingError: UserFacingError?
    @State private var busy = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Image(systemName: "car.side.fill")
                    .font(ToggTheme.text(.display)).foregroundStyle(.teal)
                    .frame(maxWidth: .infinity).padding(.vertical, 24)
                Text(vehicle.title).font(.largeTitle.bold())
                Text(vehicle.plate.isEmpty ? vehicle.vin : vehicle.plate).foregroundStyle(.secondary)
                HStack(spacing: 12) {
                    metric("Batarya", value: telemetry?.batteryPercent, unit: "%", icon: "battery.100percent")
                    metric("Tahmini menzil", value: telemetry?.rangeKM, unit: "km", icon: "road.lanes")
                }
                if let percent = telemetry?.batteryPercent {
                    ProgressView(value: percent, total: 100).tint(.teal)
                        .accessibilityLabel("Batarya yüzde \(Int(percent.rounded()))")
                }
                if let auxiliary = telemetry?.auxiliaryBatteryPercent {
                    Label("12 V akü: \(AuxiliaryBatteryPolicy.percentText(auxiliary) ?? "—")", systemImage: "bolt.batteryblock")
                        .font(.subheadline)
                }
                if let receivedAt {
                    Text("Son sorgu: \(receivedAt.formatted(date: .omitted, time: .standard))")
                        .font(.caption).foregroundStyle(.secondary)
                    Text("Servis verisi gecikmeli olabilir. Bu saat, verinin araçta ölçüldüğü zaman değildir.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Label("Kilit durumu henüz okunmuyor", systemImage: "lock.questionmark")
                    .font(.subheadline).foregroundStyle(.secondary)
                NavigationLink("Bluetooth komutlar (kilit, bagaj, sürüş)") {
                    CommandView(vehicle: vehicle, api: api)
                }
                Button { Task { await refresh() } } label: {
                    Label("Araç bilgilerini yenile", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity)
                }.buttonStyle(.borderedProminent).disabled(busy)
                if busy { ProgressView() }
                if let facingError {
                    ErrorBanner(error: facingError, onRetry: { Task { await refresh() } },
                                onDismiss: { self.facingError = nil })
                }
                if !result.isEmpty {
                    DisclosureGroup("Teknik servis yanıtı") {
                        Text(result).font(.system(.caption, design: .monospaced)).textSelection(.enabled)
                    }
                }
                NavigationLink("Servis kartı") { ServiceView(vehicle: vehicle, api: api) }
                NavigationLink("Destek notları (ticket ID gerekli)") {
                    TicketNotesView(ticketId: "", api: api)
                }
            }.padding().frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Araç bilgileri")
        .task { await refresh() }
        .refreshable { await refresh() }
    }

    private func metric(_ title: String, value: Double?, unit: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon).font(.caption).foregroundStyle(.secondary)
            Text(value.map { "\($0.formatted(.number.precision(.fractionLength(0)))) \(unit)" } ?? "—")
                .font(.title2.bold()).monospacedDigit().minimumScaleFactor(0.6).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding().background(.teal.opacity(0.1), in: RoundedRectangle(cornerRadius: 18))
    }

    @MainActor
    private func refresh() async {
        guard !busy else { return }
        busy = true
        facingError = nil
        defer { busy = false }
        do {
            let response = try await api.details(for: vehicle)
            let parsed = try VehicleTelemetry(data: Data(response.utf8))
            try Task.checkCancellation()
            result = response
            telemetry = parsed
            receivedAt = Date()
        } catch is CancellationError {
            return
        } catch { self.facingError = .from(error) }
    }
}

struct DiscoveryView: View {
    @StateObject private var bluetooth = BluetoothDiscovery()
    @Environment(\.scenePhase) private var phase
    var body: some View {
        List {
            Text(bluetooth.status)
            Button(bluetooth.scanning ? "Durdur" : "Araç servisini tara") {
                bluetooth.scanning ? bluetooth.stop() : bluetooth.start()
            }.disabled(bluetooth.activeDeviceID != nil)
            ForEach(bluetooth.devices) { device in
                Button { bluetooth.connect(to: device.id) } label: {
                    VStack(alignment: .leading) {
                        Text(device.name)
                        Text("Tarama: \(device.rssi) dBm • Bağlanmak için dokun").font(.caption)
                        if device.name.hasPrefix("My T-SAS") {
                            Text("My T-SAS adayı; VIN-ad eşleşmesi ve servis UUID'leri yalnızca tanı amaçlıdır.")
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                }.disabled(bluetooth.activeDeviceID != nil)
            }
            if bluetooth.activeDeviceID != nil {
                Section("Bağlantı tanısı") {
                    ForEach(bluetooth.channels, id: \.self) { Text($0).font(.caption) }
                    if let rssi = bluetooth.connectionRSSI { Text("Bağlantı sinyali: \(rssi) dBm") }
                    Button("Sinyali yenile") { bluetooth.refreshRSSI() }.disabled(!bluetooth.discoveryComplete)
                    Button("Bağlantıyı kes", role: .destructive) { bluetooth.disconnect() }
                }
            }
            Section("Tanı") {
                Text("Bu tarama yalnızca yakın BLE cihazlarını gösterir. My T-SAS adı ve servis UUID'leri sahiplik veya yetkilendirme kanıtı değildir. VIN-ad eşleşmesi, bond durumu ve servis UUID'leri yalnızca tanı amaçlıdır.")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("Bu tarama yakın cihazları gösterir; sahiplik veya mesafe kanıtı değildir.")
                .font(.footnote).foregroundStyle(.secondary)
        }
        .navigationTitle("Bluetooth")
        .onDisappear { bluetooth.shutdown() }
        .onChange(of: phase) { _, phase in if phase == .background { bluetooth.shutdown() } }
    }
}
