# Toqdas iOS — Module Dependencies

**Proje:** ToqdasIOS  
**Tarih:** 22.11.2026  
**Kural:** Mevcut bağımlılıklar kaynak koddan gözlemlenen durumdur; hedef bağımlılıklar geçiş planıyla ilişkilidir.

---

## 1. Mevcut modül grafiği

```mermaid
graph TD
    subgraph AppTarget["Toqdas (iOS App)"]
        APP[App/* SwiftUI + Coordinators]
        GM[GarageModel / ToqdasApp.swift]
        DV[DashboardView + Extensions]
    end

    subgraph CoreTarget["ToqdasCore (SPM)"]
        COREBLE[BleConnection + BLEProtocol]
        CORENET[Core/Networking ToggAPI]
        COREPOL[Policies / Gates / Guards]
        CORESTORE[Stores / Persistence]
        COREMODEL[Models / Telemetry / Protocol]
        COREKEY[Key / Cert / Discovery]
    end

    subgraph SharedTarget["Shared"]
        WL[WatchLink]
        WSS[VehicleWidgetSnapshot]
        BD[BluetoothDiscovery]
    end

    subgraph Extensions["Extensions"]
        WIDGET[ToqdasWidget]
        WATCH[ToqdasWatch + WatchWidget]
    end

    subgraph System["Apple / System"]
        F[Foundation]
        UI[SwiftUI/UIKit]
        CB[CoreBluetooth]
        SEC[Security/Keychain]
        WC[WatchConnectivity]
        WK[WidgetKit]
        NET[URLSession/Network]
    end

    APP --> COREBLE
    APP --> CORENET
    APP --> COREPOL
    APP --> CORESTORE
    APP --> COREMODEL
    APP --> WL
    APP --> WSS
    GM --> COREBLE
    GM --> CORENET
    DV --> COREPOL
    DV --> CORESTORE
    COREBLE --> CB
    COREBLE --> SEC
    CORENET --> NET
    CORENET --> SEC
    WL --> WC
    WIDGET --> WSS
    WIDGET --> WK
    WATCH --> WL

    classDef app fill:#fff3e0,stroke:#ef6c00;
    classDef core fill:#e3f2fd,stroke:#1565c0;
    classDef shared fill:#e8f5e9,stroke:#2e7d32;
    classDef ext fill:#f3e5f5,stroke:#6a1b9a;
    class APP,GM,DV app;
    class COREBLE,CORENET,COREPOL,CORESTORE,COREMODEL,COREKEY core;
    class WL,WSS,BD shared;
    class WIDGET,WATCH ext;
```

---

## 2. Fiziksel dizin bağımlılıkları

| Kaynak | Bağımlı olduğu | Tür | Risk |
|---|---|---|---|
| `App/ToqdasApp.swift` (GarageModel) | `ToggAPI`, `BleConnection`, `WatchLink`, stores | Concrete composition | Yüksek |
| `App/DashboardView+*.swift` | `BleConnection`, `GarageModel`, `BLECommandPolicy`, stores | View → concrete + policy | Orta |
| `App/BleLinkCoordinator.swift` | `BleConnection`, `ToggAPI`, preferences | Coordinator → concrete | Orta |
| `Core/BleConnection.swift` | CoreBluetooth, Security, Core policies/models | Infrastructure monolith | Yüksek |
| `Core/Networking/ToggAPI.swift` | URLSession, SessionStore, DTO/model | Network monolith | Orta |
| `Shared/WatchLink.swift` | WatchConnectivity, snapshot models | Platform bridge | Orta (Swift 6 Sendable hassas) |
| `Widget/ToqdasWidget.swift` | `VehicleWidgetSnapshot`, WidgetKit | Read-only consumer | Düşük |

---

## 3. Core içi alt alanlar

```mermaid
graph LR
    subgraph Core
        BLE[BLE Transport/Auth/Command]
        NET[Networking/ToggAPI]
        POL[Policies & Guards]
        STORE[Stores]
        MODEL[Models/Telemetry/Protocol]
        VOICE[Voice]
        KEY[Key/Cert/Discovery]
        WATCH[Watch Snapshot/Policy]
    end

    BLE --> POL
    BLE --> MODEL
    BLE --> STORE
    NET --> MODEL
    NET --> STORE
    VOICE --> POL
    VOICE --> MODEL
    KEY --> MODEL
    WATCH --> MODEL
    STORE --> MODEL
    POL --> MODEL
```

**Gözlem:** Çoğu alt alan `Model` tiplerine akıyor; bu sağlıklı. Risk, `BleConnection` ve `ToggAPI` gibi büyük concrete sınıfların birden çok sorumluluğu aynı anda taşımasıdır.

---

## 4. Hedef bağımlılık yönü

```mermaid
flowchart TB
    subgraph Presentation
        V[SwiftUI Views]
        VM[Feature ViewModels]
    end
    subgraph Domain
        UC[Use Cases / Interactors]
        RP[Repository / Service Protocols]
        ENT[Entities / Value Policies]
    end
    subgraph Data
        RI[Repository Implementations]
        API[ToggAPIClient]
        BLE[BleTransport/Auth/Command Services]
        PERS[Stores/Keychain/UserDefaults]
    end
    subgraph CoreInfra
        LOG[Logging/Diagnostics]
        ERR[UserFacingError]
        NET[Networking primitives]
    end

    V --> VM
    VM --> UC
    UC --> RP
    UC --> ENT
    RI --> RP
    RI --> API
    RI --> BLE
    RI --> PERS
    API --> NET
    BLE --> LOG
    RI --> ERR
```

**Kural:** Bağımlılıklar içe (domain) akar; domain Apple framework detaylarına mümkün olduğunca bağımlı olmaz. Mevcut Core zaten bu yöne kısmen yakın; App tarafı halen concrete bağımlı.

---

## 5. Bağımlılık ihlalleri / sıcak noktalar

| # | Bulgu | Öncelik | Öneri |
|---:|---|---|---|
| D1 | `GarageModel` concrete `ToggAPI` + `BleConnection` oluşturuyor | P0 | DIContainer üzerinden protokol enjekte et; üretim wiring App entry'de kalsın |
| D2 | View extension'lar doğrudan `ble`, `model`, `vehicle` state'ine dokunuyor | P1 | Feature ViewModel + intent fonksiyonları; View sadece binding/render |
| D3 | `BleConnection` hem transport hem auth hem komut hem UI-observable state | P0 | BLEService yüzeyini koruyarak iç bileşenlere böl (Transport/Auth/Command/Telemetry) |
| D4 | `ToggAPI` 1034 satır tek sınıf | P1 | Endpoint gruplarına böl (Auth/Vehicle/Climate/Drive/Service/Key) |
| D5 | `WatchLink` Swift 6 Sendable hassasiyeti | P1 | @MainActor izolasyon veya açık Sendable sözleşmesi; WCSession delegate sınırı izole et |
| D6 | `StorageKeys`/UserDefaults erişimi dağınık | P2 | PreferenceStore protokolü + feature-scoped store'lar |
| D7 | Shared kodda platform koşulları (`#if os(...)`) | P2 | Küçük adapter/protocol ile platform farkını izole et |

---

## 6. Dış bağımlılıklar

| Bağımlılık | Kullanım | Not |
|---|---|---|
| CoreBluetooth | BLE tarama/bağlantı/GATT | `BleConnection` merkezli |
| Security / Keychain | P-256 anahtar, oturum | `PhoneKeyStore`, SessionStore |
| WatchConnectivity | iPhone↔Watch snapshot/komut köprüsü | Komut kuyruğu yok; idempotent refresh kuyruğu var |
| WidgetKit | Timeline yenileme | Salt okunur; komut yok |
| URLSession | REST/gRPC-over-HTTP/2 | `ToggAPI` içinde manuel framing |

Üçüncü parti SPM bağımlılığı minimal; risk ağırlığı Apple framework'leri ve Togg backend sözleşmesindedir.
