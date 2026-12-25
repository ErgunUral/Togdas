import LocalAuthentication
import SwiftUI
import UIKit
import UserNotifications

/// Alt menü: her sekmenin **tek işi** var. İklimlendirme ayrı sekme değil,
/// "Araç → Tüm kontroller" derinliğinde (klima sık kullanılan bir eylem
/// olarak hızlı karolarda da duruyor).
enum DashboardTab: String, CaseIterable, Identifiable {
    case vehicle, energy, care, assistant, account

    var id: String { rawValue }

    var title: String {
        switch self {
        case .vehicle: return "Araç"
        case .energy: return "Enerji"
        case .care: return "Bakım"
        case .assistant: return "Asistan"
        case .account: return "Hesap"
        }
    }

    var icon: String {
        switch self {
        case .vehicle: return "car.side.fill"
        case .energy: return "bolt.car.fill"
        case .care: return "wrench.and.screwdriver.fill"
        case .assistant: return "sparkles"
        case .account: return "person.crop.circle"
        }
    }
}

enum DashboardAlert: Identifiable {
    case notice(String)
    case confirm(DashboardCommand)

    var id: String {
        switch self {
        case .notice(let text): return "notice:" + text
        case .confirm(let command): return "confirm:" + command.rawValue
        }
    }
}

// PremiumControlsSection (App/Dashboard/PremiumControlsSection.swift) bu
// komutları parametre olarak alır; erişim düzeyi internal'e açıldı.
enum DashboardCommand: String, Identifiable {
    case lock, unlock, trunkOpen, trunkClose, windowsOpen, windowsClose
    case automaticLockOn, automaticLockOff, climateOn, climateOff

    var id: String { rawValue }

    var detail: String {
        switch self {
        case .lock: return "Kapılar kilitlenecek; kilit onaylanınca camlar kapatılmaya çalışılacak. Cam konumu doğrulanamaz, açık cam kalmış olabilir."
        case .unlock: return "Kapı kilitleri açılacak."
        case .trunkOpen: return "Arka bagaj açılacak."
        case .trunkClose: return "Arka bagaj kapatılacak."
        case .windowsOpen: return "Yan camlar kademeli açılacak. Park hâlinde açık cam bırakmayın (yağmur/hırsızlık riski). Cam konumu doğrulanamaz; çevrede engel olmadığından emin olun."
        case .windowsClose: return "Yan camlar kademeli kapatılacak. Tam kapanmazsa yeniden dokunun; cam konumu doğrulanamaz."
        case .automaticLockOn: return "Yakınlık otomasyonu etkinleştirilecek. Bu onay araç komutu göndermez; yaklaşma/uzaklaşma otomasyonu yönetilir."
        case .automaticLockOff: return "Yakınlık otomasyonu kapatılacak; araca komut gönderilmez."
        case .climateOn: return "Klima uzaktan açılacak. Komut Togg uzaktan kontrol servisine gönderilir; sonuç araç durumundan doğrulanır."
        case .climateOff: return "Klima uzaktan kapatılacak. Komut Togg uzaktan kontrol servisine gönderilir; sonuç araç durumundan doğrulanır."
        }
    }
}

struct DashboardView: View {
    @ObservedObject var model: GarageModel
    let vehicle: Vehicle
    @AppStorage(StorageKeys.theme) var themeName = ToggThemeStyle.corporate.rawValue
    @AppStorage(StorageKeys.dashboardLayout) var layoutName = DashboardLayoutStyle.classic.rawValue

    @EnvironmentObject var ble: BleConnection
    /// Reduce Motion: kaydırma/büyüme animasyonlarını kapatır (U3).
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    @StateObject var proximity: ProximityViewModel
    @StateObject var climate: ClimateViewModel
    @StateObject var vm: DashboardViewModel
    @State var vehiclePhoto: UIImage?
    @State var vehiclePhotoBusy = false
    /// API'den gelen model/renk ve paketlenen renk render'ı. Kullanıcı
    /// fotoğrafı yoksa kart otomatik olarak bunu gösterir.
    @State var vehicleAppearance: VehicleAppearance?
    @State var vehicleRenderImage: UIImage?

    init(model: GarageModel, vehicle: Vehicle) {
        self.model = model
        self.vehicle = vehicle
        _proximity = StateObject(wrappedValue: ProximityViewModel(ble: model.ble, vehicle: vehicle, model: model))
        _climate = StateObject(wrappedValue: ClimateViewModel(model: model, vehicle: vehicle))
        _vm = StateObject(wrappedValue: DashboardViewModel(model: model, vehicle: vehicle))
    }

    @State var error: String?
    @State var showCommands = false
    @State var showQuickStart = false
    @State var showDesignPreview = false
    @State var showAllControls = false
    @State var showEnergyDetails = false
    @State var showCareDiagnostics = false
    /// Son **imzalı** kilit/bagaj/sürüş özeti (diskten). BLE oturumu
    /// kapandığında ekran "hiç yok" yerine "son bilinen + yaş" gösterir.
    @State var showOnboarding = false
    @AppStorage("toqdas.onboarding.seen.v1") var onboardingSeen = false
    @State var showDetail = false
    @State var showSettings = false
    /// Geliştirme: Ayarlar'ın belirli sayfasını açılışta açmak için.
    @State var debugSettingsPage: SettingsPage?
    /// Ayarlar'dan elle seçilen araç boyası (nil = otomatik).
    @State var vehicleColorOverride: String?
    @State var showDiscovery = false
    @State var showService = false
    @State var showExperience = false
    @State var showStations = false
    @State var showBLESetupGuide = false
    @State var authBusy = false
    @State var showRepairConfirm = false
    @State var showKeyDiscovery = false
    @State var alert: DashboardAlert?
    @AppStorage(GaragePreferences.keepConnectedKey) var keepBLEConnected = false
    @StateObject var voice = VoiceAssistant()
    @State var showVoice = false
    @State var voiceSourcedConfirm = false
    /// "Hazır olunca bildir": yalnız kullanıcı isterse, bağlantı + taze
    /// telemetri hazır olduğunda tek bir yerel bildirim gönderilir.
    /// Android .57 paritesi: tek biletl açma + 30 sn belirsizlik guard'ı.
    /// Android .57 paritesi: yaklaşma karar gecikmesi ölçümü.
    /// GATT örneklerinden uygun aralık önerisi; kalibrasyonsuz oturumda çalışır.
    @State var showProximityConfirmation = false
    @State var showProximityGuide = false
    @State var showScenarioGuide = false
    @State var scenarioGuideSection: ScenarioSection?
    /// BLE kopmasının ilk gözlendiği an. Kısa kopmalarda yakınlık döngüsü
    /// korunur; 2 dakikayı aşan kopmada uzak taban şartı yeniden kurulur
    /// (`ProximitySessionSplitPolicy`).
    @State var bleSplitStartedAt: Date?
    var drivingStats: DrivingStatsStore { DrivingStatsStore(vin: vehicle.vin) }
    let auxiliaryHistoryStore = AuxiliaryBatteryHistoryStore(store: UserDefaults.standard)
    let notificationDedupe = NotificationDedupe(store: UserDefaults.standard)
    let noticeThrottle = NoticeThrottle(store: UserDefaults.standard)
    let proximitySettings = ProximitySettings(store: UserDefaults.standard)
    let climateSettings = ClimateSettings(store: UserDefaults.standard)
    let preferences = GaragePreferences()
    let notificationPoster = SystemNotificationPoster()
    /// UI testinde ağ ve CoreBluetooth tarafı sessizleştirilir; yalnız yerel
    /// fixture verisi ve komut kapısı gösterimi test edilir.
    var usesUITestFixture: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-uiTestFixture")
        #else
        false
        #endif
    }


    func checkTirePressure(_ tires: [TireReading]) {
        let policy = TirePressureSettings().policy
        let alerts = policy.alerts(for: tires)
        guard !alerts.isEmpty else { return }

        // Aynı lastik için günde bir kez bildirim (`NotificationDedupe`).
        let vin = vehicle.vin
        var notifiedAny = false
        for alert in alerts {
            let key = StorageKeys.tireNotified(vin, position: alert.position.rawValue, severity: String(describing: alert.severity))
            guard notificationDedupe.shouldNotify(key: key) else { continue }
            notificationDedupe.record(key: key)
            notifiedAny = true
        }
        guard notifiedAny else { return }

        NotificationPoster.requestAuthorization(using: notificationPoster)
        let critical = alerts.contains { $0.severity == .critical }
        let detail = alerts
            .sorted { $0.pressurePSI < $1.pressurePSI }
            .map { "\($0.position.title) \(TurkishFormat.decimal($0.pressurePSI, digits: 0)) PSI" }
            .joined(separator: ", ")
        NotificationPoster.post(
            NotificationPoster.Draft(
                identifier: "tire-pressure-\(vin)",
                title: critical ? "Kritik lastik basıncı" : "Lastik basıncı uyarısı",
                body: "\(detail). Eşik: \(Int(policy.lowThresholdPSI.rounded())) PSI."
            ),
            using: notificationPoster
        )
    }
    /// Son manuel komuttan sonra düğmelerin devre dışı kalacağı an.
    /// Telemetri 25+ sn gecikebildiği için komut spam'ini engeller.
    /// Otomatik açma sonrası aracın kendi kendine kilitlemesine karşı tek
    /// doğrulama denemesi (32 sn) ve 90 sn kilitleme grace'i.
    /// Otomatik yakınlık komutunun sonucu beklenirken türü ve zamanı;
    /// yalnız 60 sn içindeki sonuç bildirime dönüşür (manuel komutlar hariç).
    /// Uzaklaşınca kilitleme bileti: araç, dijital anahtar güçlü sinyaldeyken
    /// kilit komutunu onaylayıp uygulamıyor (ölçüm 2026-11-17: yakın 7/7 red,
    /// uzak 6/6 uygulama). Bilet, tek komutu sinyal zayıfladığı an gönderir.

    // Önizleme durumları (henüz araca bağlı değil)
    @AppStorage(StorageKeys.chargeCapacityKWh) var chargeCapacityKWh = 88.5
    @AppStorage(StorageKeys.chargePricePerKWh) var chargePricePerKWh = 10.0
    @AppStorage(StorageKeys.chargePriceDCPerKWh) var chargePriceDCPerKWh = 0.0

    var dashboardHeader: some View {
        DashboardHeader(
            email: model.api.accountEmail() ?? "Togg ID",
            vehicle: vehicle,
            badge: vehicleBadge,
            connected: telemetryFreshness.source != .none && !telemetryFreshness.isStale,
            updatedAt: vm.updatedAt,
            receivedAt: vm.cloudReceivedAt,
            location: vm.telemetry?.coordinateText,
            busy: vm.isBusy,
            vehicles: model.vehicles,
            selectedVin: vehicle.vin,
            onSelectVehicle: { model.select($0) },
            onRefresh: { Task { await refresh() } },
            onOpenVoice: { showVoice = true },
            onOpenCommands: { showCommands = true },
            onOpenService: { showService = true },
            onOpenExperience: { showExperience = true },
            onOpenAccount: { vm.tab = .account },
            onOpenDetail: { showDetail = true },
            onOpenDiscovery: { showDiscovery = true },
            onOpenScenarioGuide: {
                scenarioGuideSection = nil
                showScenarioGuide = true
            },
            onOpenDesignPreview: { showDesignPreview = true },
            onLogout: { model.logout() },
            themeName: $themeName,
            layoutName: $layoutName,
            onOpenSettings: { showSettings = true }
        )
    }

    /// Eksik değer "—" olarak gösterilir; 0 değerli araç verisi "0" ve "%0"
    /// olarak korunur. Eksik veriyi 0'a sıkıştırmayan tipli gösterim.

    var body: some View {
        bodySheets
            .onChange(of: model.geofence.isInsideHome) { _, _ in refreshProximityGateForPlace() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    proximity.resumePendingUnlockIfNeeded()
                    WeeklyDigestNotifier.refresh(vin: vehicle.vin)
                }
            }
            .navigationDestination(isPresented: $showDetail) {
                VehicleDetail(vehicle: vehicle, api: model.api)
            }
            .navigationDestination(isPresented: $showService) {
                ServiceView(vehicle: vehicle, api: model.api)
            }
            .navigationDestination(isPresented: $showExperience) {
                DriveExperienceView(vehicle: vehicle, api: model.api)
            }
            .navigationDestination(isPresented: $showStations) {
                ChargingStationsView()
            }
            .navigationDestination(isPresented: $showSettings) {
                settingsRoot
            }
            #if DEBUG
            // Geliştirme: `-openSettings <sayfa>` alt sayfayı doğrudan açar. Gezinme hedefi
            // kökte tanımlı (Ayarlar içinde değil): iç içe hedef ilk açılışta çalışmıyordu.
            .navigationDestination(isPresented: Binding(
                get: { debugSettingsPage != nil },
                set: { if !$0 { debugSettingsPage = nil } }
            )) {
                settingsPage(debugSettingsPage ?? .vehicle)
            }
            .task {
                // Geliştirme: `-openSettings 1` ile açılışta Ayarlar (ekran kontrolü).
                let pageName = UserDefaults.standard.string(forKey: "openSettings")
                if let pageName {
                    try? await Task.sleep(nanoseconds: 1_500_000_000)
                    showSettings = true
                    if let page = SettingsPage(rawValue: pageName) {
                        try? await Task.sleep(nanoseconds: 800_000_000)
                        debugSettingsPage = page
                    }
                }
            }
            #endif
    }
}
