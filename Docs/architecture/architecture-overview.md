# Toqdas iOS — Architecture Overview

**Proje:** ToqdasIOS (`/Users/ergunural/AndroidStudioProjects/ToqdasIOS`)  
**Platform:** iOS 16+ (uygulama), macOS 13+ (Core SPM testleri)  
**Dil/SDK:** Swift 5.0 (Xcode target), `swift-tools-version: 5.9` (Package.swift)  
**Tarih:** 22.11.2026  
**Kapsam:** Tüm repo (App, Core, Shared, Widget, Watch, Tests, UITests, E2E) — kaynak kod değiştirilmedi, yalnızca mimari dokümantasyon üretildi.

---

## 1. Yönetici özeti

Toqdas, Togg araçları için native iOS uygulamasıdır: BLE dijital anahtar, araç komutları (kilit/bagaj/cam), telemetri, yakınlık otomasyonu, şarj/bütçe, sürüş istatistikleri, servis/bakım, sesli komut, anahtar paylaşımı/keşfi ve Watch/Widget yüzeylerini içerir.

**Mevcut mimari:** Modüler monolit. `Core/` SPM paketi (`ToqdasCore`) iş kurallarını, BLE/protokol/policy/store katmanlarını taşır; `App/` SwiftUI sunumu, koordinasyon ve bazı veri/iş mantığını hâlâ barındırır. `Shared/` iOS+watchOS ortak köprüsü; `Widget/` ve `Watch/` ince tüketicilerdir.

**Olgunluk sinyalleri:**
- 654 birim test (Core, SPM) ve 14 XCUITest mevcut.
- Policy deseni yaygın (`*Policy`, `*Gate`, `*Guard`) — karar mantığı büyük ölçüde saf değer tiplerinde.
- BLEService protokolü ve DIContainer iskeleti var; tam DI geçişi tamamlanmadı.
- DashboardView 4101 satırdan 246 satıra bölündü (10 extension); ViewModel çıkarımı henüz tamamlanmadı.

---

## 2. Teknoloji yığını ve yapılandırma

| Alan | Mevcut durum | Kaynak/kanıt |
|---|---|---|
| UI | SwiftUI | `App/*.swift` |
| Minimum iOS | 16.0 | `Package.swift` platforms `.iOS(.v16)` |
| Swift tools | 5.9 | `Package.swift` |
| Xcode Swift version | 5.0 (target ayarı) | `Toqdas.xcodeproj/project.pbxproj` |
| Concurrency | async/await, Task, @MainActor, Combine (kısmi) | `@MainActor` ~69, `ObservableObject` ~11 |
| BLE | CoreBluetooth | `Core/BleConnection.swift` |
| Ağ | URLSession, REST/gRPC (manuel HTTP/2) | `Core/Networking/ToggAPI.swift` (1034 satır) |
| Güvenlik | Keychain/SecKey, P-256 | `Core/Key*.swift`, `BleConnection` |
| Persistence | UserDefaults (app group/suite), Keychain | `Core/*Store.swift`, `StorageKeys` |
| Watch köprüsü | WatchConnectivity | `Shared/WatchLink.swift` |
| Widget | WidgetKit | `Widget/ToqdasWidget.swift` |
| Test | XCTest (SPM), XCUITest | `Tests/` 83 dosya, 654 test; `UITests/` |

---

## 3. Mevcut mimari yaklaşım

### 3.1 Katman haritası

```mermaid
flowchart TB
    subgraph Presentation["Presentation (SwiftUI)"]
        DV[DashboardView + 10 extensions]
        CV[CommandView]
        LV[LoginView / Account / Service / Drive / ...]
        VM[ViewModel'ler: ProximityViewModel iskeleti, VoiceAssistant]
    end

    subgraph AppCoord["App Coordination"]
        TA[ToqdasApp.swift / GarageModel]
        BLC[BleLinkCoordinator]
        LC[LoginCoordinator]
        DI[DIContainer (iskelet)]
    end

    subgraph DomainCore["Domain / Policy / Store (Core SPM)"]
        POL[Policies: BLECommandPolicy, ProximityGate, VoiceCommandPolicy...]
        STORE[Stores: VehicleCommandStatusStore, CloudSnapshotStore...]
        MODEL[Models: BleTelemetry, Vehicle, WatchSnapshot...]
    end

    subgraph DataInfra["Data / Infrastructure"]
        API[ToggAPI (Core/Networking, 1034 satır)]
        BLE[BleConnection (1740 satır, God class)]
        KEY[Key/Cert: PhoneKeyStore, KeyDiscovery...]
    end

    subgraph Platform["Platform Surfaces"]
        SH[Shared: WatchLink, VehicleWidgetSnapshot]
        W[Widget]
        WT[Watch]
    end

    DV --> TA
    CV --> TA
    LV --> TA
    TA --> BLC
    TA --> API
    TA --> BLE
    TA --> DI
    BLC --> BLE
    BLC --> API
    DV --> POL
    DV --> STORE
    BLE --> POL
    BLE --> MODEL
    API --> MODEL
    TA --> SH
    SH --> W
    SH --> WT
```

### 3.2 Değerlendirme

| Boyut | Durum | Not |
|---|---|---|
| Ayrım | Kısmi | Core policy/store iyi ayrılmış; App hâlâ iş mantığı taşıyor |
| Test edilebilirlik | Orta | Core 654 test; App ViewModel/birim testi az |
| Bağımlılık yönü | Kısmen doğru | Core App'a bağımlı değil; App doğrudan Core concrete tiplerine bağlı |
| Değişim maliyeti | Orta-Yüksek | BleConnection ve GarageModel/ToqdasApp değişiklikleri geniş etki yaratır |
| Swift 6 hazırlığı | Kısmi | `SWIFT_VERSION=5.0`, `strict-concurrency` hedefi; VoiceSession Sendable hazırlığı yapıldı; tam 6.0 geçişi bekliyor |

---

## 4. Modül sınırları (mevcut)

| Modül | Yol | Dosya | Sorumluluk | Bağımlılık |
|---|---:|---:|---|---|
| App | `App/` | ~54 swift | UI, koordinasyon, bazı iş akışları | Core, Shared, SwiftUI, Combine, CoreBluetooth |
| Core | `Core/` | ~87 swift | BLE, policy, store, model, key, voice, networking | Foundation, CoreBluetooth, Security |
| Shared | `Shared/` | 3 swift | WatchConnectivity, widget snapshot, BLE discovery | Foundation, WatchConnectivity, WidgetKit |
| Widget | `Widget/` | 1 swift | Ana ekran widget (salt okunur) | Shared, WidgetKit |
| Watch | `Watch/` | 2 swift | Saat uygulaması/complication | Shared, WatchKit |
| Tests | `Tests/` | 83 swift | Core birim testleri | ToqdasCore |
| UITests | `UITests/` | 11 swift | UI smoke/akış testleri | App |

*Dosya sayıları `find` ile App/Core/Shared/Watch/Widget üzerinde alınmıştır; build dizinleri hariçtir.*

---

## 5. Kritik veri akışları

### 5.1 Cloud telemetri
```mermaid
sequenceDiagram
    participant UI as DashboardView
    participant GM as GarageModel
    participant API as ToggAPI (Core/Networking)
    participant CS as CloudSnapshotStore

    UI->>GM: refresh / görünüm lifecycle
    GM->>API: vehicles/details/telemetry
    API-->>GM: DTO/model
    GM->>CS: cache snapshot
    GM-->>UI: @Published state
```

### 5.2 BLE komut
```mermaid
sequenceDiagram
    participant UI as Dashboard/CommandView
    participant POL as BLECommandPolicy
    participant BLE as BleConnection
    participant CAR as Vehicle (BLE)

    UI->>POL: rejection(code, linkReady, telemetry, now)
    alt Reddedildi
        POL-->>UI: rejection reason (UI gösterir)
    else İzin verildi
        UI->>BLE: lock/unlock/trunk/windows
        BLE->>CAR: GATT command frame
        CAR-->>BLE: ACK/telemetry update
        BLE-->>UI: receipt/telemetry (doğrulama telemetriye bağlı)
    end
```

### 5.3 Yakınlık otomasyonu
```mermaid
flowchart LR
    RSSI[RSSI örnekleri] --> Gate[ProximityGate]
    Gate --> Guard[ProximityCycleGuard / debounce]
    Guard --> Policy[BLECommandPolicy + cooldown/reverify]
    Policy --> BLE[BleConnection lock/unlock]
    BLE --> Receipt[Command receipt / telemetry]
    Receipt --> Store[VehicleCommandStatusStore]
    Store --> Widget[Widget/Watch güncellemesi]
```

---

## 6. Güçlü yönler

- **Policy-first kararlar:** `BLECommandPolicy`, `ProximityGate`, `ProximityCycleGuard`, `VoiceCommandPolicy` gibi kurallar saf/test edilebilir.
- **Test çekirdeği:** 654 birim test Core davranışını koruyor.
- **Bölünme başlamış:** DashboardView 246 satıra indi; ToggAPI Core/Networking'e taşındı; BLEService protokolü/DIContainer iskeleti var.
- **Platform ayrımı:** Widget salt okunur; komutlar Watch/Widget üzerinden doğrudan BLE'ye gitmez.

---

## 7. Kritik teknik borç

| Öncelik | Borç | Kanıt | Etki |
|---|---|---|---|
| P0 | `BleConnection` God class | 1740 satır, GATT+auth+command+telemetry+diagnostic | Yüksek değişim riski, test maliyeti |
| P0 | `GarageModel` monolitik koordinatör | `ToqdasApp.swift` içinde, çok sayıda bağımlılık | Sık merge çatışması, düşük izolasyon |
| P1 | App katmanı birim test açığı | `ToqdasTests` target var ama kapsam sınırlı | Regresyon riski |
| P1 | DashboardView ViewModel ayrımı eksik | `ProximityViewModel` iskelet; ana akış hâlâ View extension'larda | Davranış regresyonu riski |
| P1 | Swift 6 tam uyum eksik | SWIFT_VERSION 5.0; tam 6.0'da Sendable hataları bekleniyor | Gelecek Xcode/SDK geçiş maliyeti |
| P2 | ToggAPI tek dosya | 1034 satır, çok endpoint | Bakım ve mocklama zorluğu |
| P2 | Doküman/gerçeklik sürüklenmesi | Eski mimari dokümanlarda stale metrikler vardı | Yanlış karar riski |

---

## 8. Hedef mimari yönelimi

Hedef, "big-bang rewrite" değil, **aşamalı modülerleştirme**dir:

1. **Protocol-first sınırlar:** `BLEService`, `ToggAPIClient` benzeri arayüzlerle App→Core bağımlılığını soyutla.
2. **Feature ViewModel'leri:** Dashboard/Proximity/Climate/Voice akışlarını ViewModel'e taşı; View'lar render + intent iletsin.
3. **BleConnection bölünmesi:** Transport/Auth/Command/Telemetry/Diagnostic sorumluluklarına ayrıştır; mevcut public davranışı koru.
4. **GarageModel ayrıştırma:** Auth/VehicleSelection/Sync/Command orchestration alanlarına böl; DIContainer üzerinden enjekte et.
5. **Swift 6 geçişi:** Önce `@unchecked Sendable`/izolasyon envanteri, sonra modül modül tam uyum.

Detaylar: `module-dependencies.md`, `architecture-decisions.md`, `migration-plan.md`, `testing-strategy.md`, `project-structure.md`.
