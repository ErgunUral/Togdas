# Toqdas iOS — Module Dependencies

**Proje:** ToqdasIOS
**Tarih:** 21.11.2026

---

## 1. Modül grafiği

```mermaid
graph TD
    subgraph "Application"
        App[Toqdas App<br/>iOS 16+]
        Watch[ToqdasWatch<br/>watchOS]
        Widget[ToqdasWidget<br/>iOS 16+]
    end

    subgraph "Shared"
        Shared[Shared<br/>WatchLink, BluetoothDiscovery]
    end

    subgraph "Core (SPM)"
        Core[ToqdasCore<br/>87 dosya]
    end

    subgraph "External"
        Foundation[Foundation]
        SwiftUI[SwiftUI]
        CoreBluetooth[CoreBluetooth]
        Security[Security/Keychain]
        WidgetKit[WidgetKit]
        WatchConnectivity[WatchConnectivity]
        CloudKit[CloudKit?]
    end

    App --> Core
    App --> Shared
    Widget --> Shared
    Watch --> Shared
    Core --> Foundation
    Core --> CoreBluetooth
    Core --> Security
    App --> ToggAPI[ToggAPI<br/>REST/gRPC]
    App --> BleConnection[BleConnection<br/>BLE Transport]

    style Core fill:#e3f2fd
    style App fill:#fff3e0
    style Shared fill:#e8f5e9
    style Widget fill:#fce4ec
    style Watch fill:#f3e5f5
```

---

## 2. Modül detayları

### 2.1 ToqdasCore (SPM)

**Yol:** `Core/`
**Platform:** iOS 16+, macOS 13+
**Test:** `Tests/` (654 birim test)

| Alt modül | Dosyalar | Sorumluluk |
|---|---|---|
| BLE Transport | `BleConnection`, `BLEProtocol`, `BLETransport`, `BlePhase`, `BlePhaseLog` | GATT bağlantısı, komut gönderimi, faz yönetimi |
| BLE Policy | `BleReconnectPolicy`, `BLECommandPolicy`, `BleTimeoutPolicy`, `LockVerificationPolicy` | Yeniden bağlanma, komut kapısı, timeout |
| Proximity | `ProximityGate`, `ProximityCycleGuard`, `ProximitySettings`, `ProximityAutomation` | RSSI tabanlı yakın/uzak algılama |
| Voice | `VoiceCommand`, `VoiceCommandParser`, `VoiceCommandPolicy`, `VoiceIntent`, `VoiceChat`, `VoiceSession` | Sesli komut işleme |
| Key/Cert | `PhoneKeyStore`, `KeyIdentity`, `KeyDiscoveryPolicy`, `KeyDiscoverySession`, `KeySharing`, `KeyAudit` | P-256 anahtar, sertifika, anahtar keşfi/paylaşımı |
| Charging | `ChargingBudget`, `ChargingEstimate`, `ChargingSessionTracker` | Şarj gözlemi, bütçe, oturum takibi |
| Watch | `WatchSnapshot`, `WatchSnapshotThrottle`, `WatchComplicationStore`, `WatchDiagnostics`, `WatchSoundPolicy` | Saat snapshot, throttle, ses politikası |
| Vehicle/Telemetry | `BleTelemetry`, `VehicleStateSnapshot`, `ProtocolModels`, `GRPCProto` | Telemetri modelleri, protokol |
| Stores | `VehicleCommandStatus`, `CloudSnapshotStore`, `AuxiliaryBatteryHistoryStore`, `ChargingSessionStore`, `ChargingTargetStore`, `DeferredLockSettings` | Kalıcı veri |
| Policies | `GeofencePolicy`, `AuxiliaryBatteryPolicy`, `TirePressurePolicy`, `MaintenanceReminder`, `WidgetRefreshPolicy` | İş kuralları |
| Network | `NetworkRetryPolicy`, `ReconnectBudget` | Ağ dayanıklılığı |
| Utilities | `TurkishFormat`, `ExperienceFormat`, `UserFacingError`, `VisualTone` | Formatlama, hata, görsel |

### Bağımlılık kuralları (Core içi)
- **Policy → Model** (tek yönlü)
- **Store → Model** (tek yönlü)
- **BleConnection → Policy, Store, Protocol** (tek yönlü)
- Döngüsel bağımlılık yok

### 2.2 App Layer

**Yol:** `App/` (37 dosya)
**Bağımlılık:** Core + Shared + SwiftUI + Combine

| Modül | Dosyalar | Sorumluluk |
|---|---|---|
| Entry | `ToqdasApp.swift` | `@main`, `GarageModel`, `WindowGroup` |
| Auth | `LoginView`, `LoginCoordinator`, `SessionStore`, `BleAuth` | OAuth, oturum, BLE kimlik |
| Dashboard | `DashboardView`, `Dashboard/` (8 alt tip) | Ana ekran, tab'lar, proximity |
| Commands | `CommandView`, `QuickStartView` | BLE komutları, sürüş yetkilendirme |
| Vehicle | `VehicleDetail` (ToqdasApp içinde) | Araç detay |
| Charging | `ChargingBudgetCard`, `ChargingBudgetNotifier` | Şarj bütçesi |
| Climate | `ClimateCard` | Klima kontrolü |
| Proximity | `ProximityCalibrationSheet`, `ProximityDetectionMonitor` | Yakınlık kalibrasyonu, arka plan |
| Voice | `VoiceAssistant`, `VoiceSheet` | Sesli komut |
| Key Discovery | `KeyDiscoveryView` | BLE aday tarayıcı |
| Drive | `DriveExperienceView` | Sürüş istatistikleri |
| Service | `ServiceView` | Servis kartları |
| Maintenance | `MaintenanceCard`, `MaintenanceNotifier` | Bakım hatırlatıcıları |
| Account | `AccountCenterView` | Bildirim/ticket/abonelik |
| Stations | `ChargingStationsView`, `EPDKStationService` | EPDK istasyonları |
| API | `ToggAPI` | Backend REST/gRPC client |
| Coordinators | `BleLinkCoordinator`, `GarageModel` | BLE yaşam döngüsü, araç yönetimi |
| Utilities | `StorageKeys`, `DashboardTheme`, `DesignSystem`, `ErrorBanner` | Anahtarlar, tema, hata |

### Bağımlılık sorunları (App)
1. **ToggAPI monolitik** (1.034 satır, 20+ endpoint) — Core'a taşınmalı.
2. **BleLinkCoordinator** BLE yaşam döngüsünü yönetiyor ama `GarageModel`'de.
3. **DashboardView** (3.997 satır) — 8 alt tipe bölünmüş (Faz A), ama hâlâ büyük.

### 2.3 Shared

**Yol:** `Shared/` (3 dosya)
**Platform:** iOS + watchOS (koşullu derleme)

| Dosya | Sorumluluk |
|---|---|
| `WatchLink.swift` | iPhone ↔ Watch WCSession |
| `VehicleWidgetSnapshot.swift` | Widget veri modeli |
| `BluetoothDiscovery.swift` | BLE tarama yardımcıları |

### 2.4 Widget

**Yol:** `Widget/` (1 dosya)
**Platform:** iOS 16+
**Bağımlılık:** Shared (salt okunur)

- `ToqdasWidget.swift` — TimelineProvider, Entry, View
- Komut göndermez, yalnız görüntüleme

### 2.5 Watch

**Yol:** `Watch/` (2 dosya)
**Platform:** watchOS
**Bağımlılık:** Shared

- `ToqdasWatchApp.swift` — saat uygulaması
- `ToqdasWatchWidget.swift` — complication

---

## 3. Bağımlılık kuralları (hedef)

```mermaid
graph LR
    subgraph "Hedef katmanlar"
        Presentation[Presentation<br/>Views + ViewModels]
        Domain[Domain<br/>Use Cases + Protocols]
        Data[Data<br/>Repositories + DTOs]
        Core[Core<br/>Networking + Security]
        App[App<br/>DI + Navigation]
    end

    Presentation --> Domain
    Data --> Domain
    Data --> Core
    App --> Presentation
    App --> Domain
    App --> Data
    App --> Core

    Domain -.->|protocol| Data
    Domain -.->|protocol| Core
```

### Kurallar
1. **Domain katmanı hiçbir şeye bağımlı değil** (saf Swift).
2. **Presentation → Domain** (protocol üzerinden).
3. **Data → Domain** (protocol implementasyonu).
4. **App katmanı** tüm katmanları birleştirir (DI container).
5. **Core** altyapı sağlar (networking, security, logging).
6. **Döngüsel bağımlılık yasak.**

### Mevcut durum vs hedef

| Kural | Mevcut | Hedef |
|---|---|---|
| Domain izolasyonu | Kısmi (policy'ler Core'da) | Tam (ayrı Domain modülü) |
| Data → Domain | Yok (ToggAPI App'de) | Protocol ile |
| DI container | GarageModel (monolitik) | Ayrı container |
| Navigation | NavigationStack (tek) | Router/Coordinator pattern |

---

## 4. DI (Dependency Injection) mevcut durumu

### GarageModel (monolitik container)
```swift
final class GarageModel: ObservableObject {
    let api: ToggAPI
    let ble: BleConnection
    let preferences: GaragePreferences
    let proximityMonitor: ProximityDetectionMonitor
    let link: BleLinkCoordinator
    let geofence: GeofenceManager
    ...
}
```

**Sorun:** Tüm bağımlılıklar `GarageModel`'de toplanmış. Test edilemez (mock enjeksiyonu zor).

**Hedef:** Protocol tabanlı DI container:
```swift
protocol APIClient { ... }
protocol BLEService { ... }
protocol PreferenceStore { ... }

struct DIContainer {
    let api: APIClient
    let ble: BLEService
    let preferences: PreferenceStore
}
```

---

## 5. Bağımlılık matrisi

| Modül | Bağımlı olduğu | Bağımlı olan |
|---|---|---|
| Core | Foundation, CoreBluetooth, Security | App, Shared |
| App | Core, Shared, SwiftUI, Combine | — |
| Shared | Foundation | App, Widget, Watch |
| Widget | Shared, WidgetKit | — |
| Watch | Shared, WatchConnectivity | — |
| Tests | Core | — |

### Yasak bağımlılıklar (hedef mimaride)
- Widget → App (yasak, salt okunur)
- Watch → App (yasak, WCSession üzerinden)
- Core → App (yasak, izolasyon)
- Core → SwiftUI (yasak, UI bağımsızlığı)

---

## 6. Modül boyutları

| Modül | Dosya | Satır | Test |
|---|---|---|---|
| Core | 87 | 12.610 | 654 |
| App | 37 | 15.641 | 0 (UI test) |
| Shared | 3 | ~400 | — |
| Widget | 1 | ~200 | — |
| Watch | 2 | ~350 | — |
| UITests | 11 | ~1.200 | 14 |
| **Toplam** | **141** | **~30.161** | **668** |

### En büyük dosyalar (teknik borç göstergesi)

| Dosya | Satır | Sorun |
|---|---|---|
| `App/DashboardView.swift` | 3.997 | God view |
| `Core/BleConnection.swift` | 1.740 | Tek sorumluluk ihlali |
| `App/DriveExperienceView.swift` | 1.594 | Büyük view |
| `App/ToggAPI.swift` | 1.034 | Monolitik API client |
| `Core/ExperienceFormat.swift` | 985 | Formatlama tek dosyada |

---

## 7. Önerilen modül bölünmesi (hedef)

### Core alt modülleri (SPM multi-target)

```swift
// Package.swift (hedef)
targets: [
    .target(name: "ToqdasModels", path: "Core/Models"),
    .target(name: "ToqdasNetworking", dependencies: ["ToqdasModels"], path: "Core/Networking"),
    .target(name: "ToqdasBLE", dependencies: ["ToqdasModels"], path: "Core/BLE"),
    .target(name: "ToqdasPolicies", dependencies: ["ToqdasModels"], path: "Core/Policies"),
    .target(name: "ToqdasStores", dependencies: ["ToqdasModels"], path: "Core/Stores"),
    .target(name: "ToqdasCore", dependencies: ["ToqdasModels", "ToqdasNetworking", "ToqdasBLE", "ToqdasPolicies", "ToqdasStores"], path: "Core"),
]
```

### App feature modülleri (Xcode targets veya SPM)

```
Features/
├── Auth/          # Login, session
├── Dashboard/     # Ana ekran, tab'lar
├── Vehicle/       # Araç yönetimi
├── Proximity/     # Yakınlık otomasyonu
├── Charging/      # Şarj & enerji
├── Climate/       # Klima
├── Voice/         # Sesli komut
├── KeySharing/    # Anahtar paylaşımı
├── Maintenance/   # Bakım & servis
├── Diagnostics/   # Tanı & hata
└── Settings/      # Ayarlar
```

---

## 8. Geçiş öncelikleri

1. **ToggAPI → Core/Networking** (en yüksek etki, test edilebilirlik)
2. **BleConnection → Core/BLE** (tek sorumluluk, 1.740 satır bölünmesi)
3. **DashboardView → Features/Dashboard** (3.997 → < 500 satır)
4. **GarageModel → DI Container** (monolitik → protocol tabanlı)
5. **Navigation → Coordinator/Router** (deep link + test edilebilirlik)

Detaylı geçiş planı: `migration-plan.md`
EOF
echo "written"