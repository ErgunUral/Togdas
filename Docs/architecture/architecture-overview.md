# Toqdas iOS — Architecture Overview

**Proje:** ToqdasIOS
**Platform:** iOS 16+, Swift 5, SwiftUI
**Tarih:** 21.11.2026
**Durum:** Mevcut mimari analizi (kaynak kod değiştirilmedi)

---

## 1. Genel bakış

Toqdas, Togg araçlarının telemetri, BLE dijital anahtar, yakınlık otomasyonu, şarj ve sürüş istatistiklerini yöneten native iOS uygulamasıdır. Watch (watchOS) ve Widget (WidgetKit) eklentileriyle birlikte çalışır.

### Teknoloji yığını

| Katman | Teknoloji |
|---|---|
| UI | SwiftUI (iOS 16+) |
| State | `@State`, `@StateObject`, `@ObservedObject`, `@EnvironmentObject`, `@AppStorage` |
| Concurrency | async/await, `Task`, `@MainActor`, Combine (kısmi) |
| Networking | `URLSession`, gRPC (manual HTTP/2), REST (JSON) |
| BLE | `CoreBluetooth` (`CBCentralManager`, `CBPeripheral`) |
| Persistence | `UserDefaults` (app group + suite), Keychain (`SecKey`) |
| Modülerlik | Swift Package Manager (Core), Xcode targets (App/Widget/Watch) |
| Test | XCTest (654 birim test), XCUITest (14 test) |

### Deployment target
- iOS 16.0 minimum
- Swift 5.0 (tools 5.9)
- Xcode 15+

---

## 2. Mevcut mimari yaklaşımı

### Pattern: Modüler monolit + katmanlı

```
┌─────────────────────────────────────────────┐
│  App Layer (SwiftUI Views + ViewModels)     │
│  DashboardView, CommandView, LoginView, ...  │
├─────────────────────────────────────────────┤
│  Core Layer (SPM: ToqdasCore)               │
│  BleConnection, ToggAPI, Policies, Stores   │
├─────────────────────────────────────────────┤
│  Shared (WatchLink, BluetoothDiscovery)      │
├─────────────────────────────────────────────┤
│  Platform (Widget, Watch, Shared)           │
└─────────────────────────────────────────────┘
```

### Katman sorumlulukları

| Katman | Dizin | Sorumluluk | Test |
|---|---|---|---|
| **Presentation** | `App/*.swift` (37 dosya) | SwiftUI views, view state, kullanıcı etkileşimi | XCUITest (kısmi) |
| **Domain/Business** | `Core/*Policy.swift`, `Core/*Store.swift` | Karar mantığı, politikalar, state machine'ler | Birim test (654) |
| **Data** | `App/ToggAPI.swift`, `Core/BleConnection.swift` | API client, BLE transport, DTO parse | Kısmi |
| **Core/Infrastructure** | `Core/*.swift` (87 dosya) | Networking, security, logging, error handling | Birim test |
| **App Entry** | `App/ToqdasApp.swift` | WindowGroup, GarageModel, DI container | — |

---

## 3. Modül yapısı

### Xcode targets

| Target | Platform | Amaç | Dosya sayısı |
|---|---|---|---|
| Toqdas | iOS 16+ | Ana uygulama | 37 (App/) |
| ToqdasCore | iOS 16+ / macOS 13+ | Testli çekirdek (SPM) | 87 (Core/) |
| ToqdasWidget | iOS 16+ | Home screen widget | 1 (Widget/) |
| ToqdasWatch | watchOS | Saat uygulaması | 1 (Watch/) |
| ToqdasWatchWidget | watchOS | Saat complication | 1 (Watch/Widget/) |
| ToqdasUITests | iOS 16+ | UI smoke testler | 11 (UITests/) |
| Shared | iOS/watchOS | Paylaşılan kod | 3 (Shared/) |

### SPM paketi (Package.swift)
```swift
platforms: [.macOS(.v13), .iOS(.v16)]
products: [.library(name: "ToqdasCore", targets: ["ToqdasCore"])]
targets: [
    .target(name: "ToqdasCore", path: "Core"),
    .testTarget(name: "ToqdasCoreTests", dependencies: ["ToqdasCore"], path: "Tests")
]
```

---

## 4. Veri akışı

### Cloud → App
```
ToggAPI (REST/gRPC) → GarageModel → DashboardView (SwiftUI)
                                    ↓
                              CloudSnapshotStore (cache)
```

### BLE → App
```
BleConnection (CoreBluetooth) → BleTelemetry → DashboardView
                                    ↓
                              BleConnection.state (READY/telemetry)
                                    ↓
                              BLECommandPolicy (gate) → command send
```

### App → Widget/Watch
```
VehicleCommandStatusStore.save() → NotificationCenter → WidgetKit reload
WatchSnapshot → WatchLink (WCSession) → Watch app
```

### Yakınlık otomasyonu
```
RSSI (GATT) → ProximityGate → ProximityCycleGuard → ble.lock/unlock()
                                    ↓
                              AutomaticCommandLedger (dedup)
                                    ↓
                              VehicleCommandStatusStore → widget/saat
```

---

## 5. Mevcut mimari değerlendirmesi

### Güçlü yönler

| Alan | Kanıt |
|---|---|
| Policy deseni | `BleReconnectPolicy`, `BLECommandPolicy`, `VoiceCommandPolicy`, `ProximityCycleGuard` — saf değer tipleri, UI ince tüketici |
| Core izolasyonu | SPM ile Core bağımsız test edilebilir (654 test) |
| Test edilebilirlik | Policy'ler `now: Date` parametresi ile deterministik |
| Güvenlik | Keychain (P-256), sertifika akışı, `@MainActor` izolasyonu |
| Hata yönetimi | `UserFacingError`, `BleFailure`, `BleIssue` tipli hatalar |
| Tanı | `BLEDiagnosticReport`, `BlePhaseLog`, `BleSessionQuality` |

### Teknik borçlar (önem derecesine göre)

#### Yüksek

| # | Sorun | Kanıt | Etki |
|---|---|---|---|
| 1 | **DashboardView god-file** (3.997 satır) | `App/DashboardView.swift` | Bakım, test edilemezlik |
| 2 | **App katmanı 0 birim test** | `Tests/` yalnızca Core | Regresyon riski |
| 3 | **Global mutable state** | `GarageModel` 40+ `@Published`, `BleConnection` singleton benzeri | Test edilemezlik |
| 4 | **BleConnection çok büyük** (1.740 satır) | `Core/BleConnection.swift` | Tek sorumluluk ihlali |

#### Orta

| # | Sorun | Kanıt | Etki |
|---|---|---|---|
| 5 | **ToggAPI monolitik** (1.034 satır) | `App/ToggAPI.swift` | 20+ endpoint tek sınıfta |
| 6 | **Combine + async/await karışımı** | `ToqdasApp.swift` (Cancellable), `Core/` (async) | Karmaşıklık |
| 7 | **UserDefaults key literalleri** | 20 `UserDefaults.standard` çağrısı | Yazım hatası riski |
| 8 | **Bildirim 4 ayrı desen** | DashboardView, ChargingBudgetNotifier, MaintenanceNotifier, ProximityDetectionMonitor | Tutarlılık |

#### Düşük

| # | Sorun | Kanıt | Etki |
|---|---|---|---|
| 9 | **Localization boş** | `Localizable.xcstrings` 69 bayt (boş) | Gereksiz dosya |
| 10 | **137 `print()` çağrısı** | Debug logları | Release gürültüsü |
| 11 | **BleStatusWatchdog** | Artık bağlı (BleLinkCoordinator:44) | Eski bulgu kapandı |
| 12 | **Doküman tazeliği** | `Proje-Degerlendirme-2026-11.md` 26.6k satır (güncel 30.2k) | Güncel değil |

---

## 6. Bağımlılık analizi

### Modül bağımlılık grafiği

```mermaid
graph TD
    App[App Layer<br/>DashboardView, CommandView, LoginView] --> Core[Core Layer<br/>SPM: ToqdasCore]
    App --> Shared[Shared<br/>WatchLink, BluetoothDiscovery]
    Widget[Widget] --> Shared
    Watch[Watch] --> Shared
    Core --> Foundation[Foundation]
    Core --> CoreBluetooth[CoreBluetooth]
    Core --> Security[Security/Keychain]
    App --> ToggAPI[ToggAPI<br/>REST/gRPC]
    App --> BleConnection[BleConnection<br/>BLE Transport]

    style Core fill:#e1f5fe
    style App fill:#fff3e0
    style Shared fill:#e8f5e9
```

### Bağımlılık sorunları

1. **App → Core tek yönlü** (doğru yön, korunmalı).
2. **ToggAPI App katmanında** — Core'a taşınmalı (test edilebilirlik).
3. **BleConnection Core'da** ama `@MainActor` bağımlılığı var (UI thread).
4. **Shared modülü** hem iOS hem watchOS hedefliyor; platform koşullu derleme (`#if os(watchOS)`) kullanılıyor.
5. **Widget salt okunur** — Core bağımlılığı yok, `VehicleWidgetSnapshot` ile veri alıyor.

---

## 7. Önerilen hedef mimari

### Katmanlı + Feature-Based Modular

```
ToqdasIOS/
├── App/                    # Application entry, DI container, navigation
│   ├── ToqdasApp.swift
│   ├── GarageModel.swift   # (extracted from ToqdasApp)
│   └── Navigation/
├── Features/               # Feature modülleri
│   ├── Auth/
│   │   ├── LoginView.swift
│   │   └── LoginViewModel.swift
│   ├── Dashboard/
│   │   ├── DashboardView.swift (< 500 satır)
│   │   ├── DashboardViewModel.swift
│   │   └── Components/
│   ├── Vehicle/
│   ├── Proximity/
│   ├── Charging/
│   ├── Climate/
│   ├── Voice/
│   ├── KeySharing/
│   └── Diagnostics/
├── Core/                   # SPM (testli çekirdek)
│   ├── BLE/
│   ├── API/
│   ├── Models/
│   ├── Policies/
│   ├── Stores/
│   └── Utilities/
├── DesignSystem/
├── Shared/
├── Widget/
└── Watch/
```

### Geçiş stratejisi

- **Aşamalı:** Tümünü yeniden yazmak yerine, mevcut kodu koruyarak katmanları ayır.
- **Protocol-first:** Önce protocol'leri tanımla, sonra implementasyonları taşı.
- **Test koruması:** Her taşıma adımında mevcut testler yeşil kalmalı.

---

## 8. Swift 6 uyumluluğu

- Proje Swift 5.0 ile derleniyor (tools 5.9).
- Swift 6 strict concurrency: `@Sendable`, `Sendable` conformance, actor izolasyonu.
- Mevcut kodda `@unchecked Sendable` (2 yer) ve `nonisolated` kullanım var.
- **Öneri:** Swift 6'ya geçiş aşamalı yapılmalı; önce `-strict-concurrency=complete` ile derleme, sonra düzeltme.

---

## 9. Özet

| Metrik | Değer |
|---|---|
| Toplam Swift dosyası | 136 |
| Toplam satır | 30.161 |
| Core (SPM) | 87 dosya / 12.610 satır |
| App | 37 dosya / 15.641 satır |
| Birim test | 654 |
| UI test | 14 |
| En büyük dosya | DashboardView.swift (3.997 satır) |
| Teknik borç (yüksek) | 4 madde |
| Teknik borç (orta) | 4 madde |
| Teknik borç (düşük) | 4 madde |

**Sonraki adımlar:** `migration-plan.md`'de aşamalı geçiş planı detaylandırılmıştır.
EOF
echo "written"