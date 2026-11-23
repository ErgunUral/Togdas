# Toqdas iOS — Project Structure

**Proje:** ToqdasIOS  
**Tarih:** 22.11.2026  
**Not:** Bu doküman mevcut yapıyı ve hedef yapıyı ayırır. "Mevcut" kaynak koddan gözlemlenmiştir.

---

## 1. Mevcut yapı (özet)

```text
ToqdasIOS/
├── App/                          # SwiftUI UI + koordinasyon
│   ├── DashboardView.swift       # 246 satır (bölündü)
│   ├── DashboardView+*.swift     # 10 extension
│   ├── Dashboard/                # Alt bileşenler
│   ├── ToqdasApp.swift           # @main + GarageModel
│   ├── BleLinkCoordinator.swift
│   ├── DIContainer.swift
│   ├── ProximityViewModel.swift  # iskelet
│   └── ...                       # Login, Command, Voice, Service, vb.
├── Core/                         # SPM ToqdasCore
│   ├── BleConnection.swift       # 1740 satır
│   ├── Networking/
│   │   ├── ToggAPI.swift         # 1034 satır
│   │   └── SessionStore.swift
│   ├── Protocols/
│   │   ├── BLEService.swift
│   │   └── BLEServiceConformance.swift
│   ├── *Policy.swift, *Store.swift, *Model/Telemetry*.swift
│   ├── Voice*.swift
│   ├── Key*.swift
│   └── Watch*.swift
├── Shared/                       # iOS+watchOS köprü
│   ├── WatchLink.swift
│   ├── VehicleWidgetSnapshot.swift
│   └── BluetoothDiscovery.swift
├── Widget/                       # WidgetKit extension
├── Watch/                        # watchOS app + widget
├── Tests/                        # 83 dosya, 654 test (SPM)
├── UITests/                      # 14 UI test
├── ToqdasTests/                  # App birim test target iskeleti
├── Docs/                         # Ürün/dokümantasyon (mevcut)
├── docs/architecture/            # Mimari dokümanlar (bu klasör)
├── specs/                        # feature-plan, screen-map, traceability
├── fastlane/                     # Dağıtım otomasyonu
├── scripts/                      # Yardımcı scriptler
└── Toqdas.xcodeproj/
```

---

## 2. Modül sorumlulukları

| Dizin | Sorumluluk | Kurallar |
|---|---|---|
| `App/` | SwiftUI ekranlar, kullanıcı etkileşimi, orkestrasyon | İş kuralı mümkünse policy/use-case'e taşınır; View doğrudan BLE protokolü bilmez |
| `Core/` | Test edilebilir iş mantığı, BLE, networking, policy, store, model | App'a bağımlı olmaz; Foundation/CoreBluetooth/Security sınırları net tutulur |
| `Shared/` | iPhone-Watch-Widget ortak veri/köprü | Gizli anahtar/token taşınmaz; snapshot VIN'sizleştirilebilir |
| `Widget/` | Salt okunur gösterim | Komut göndermez |
| `Watch/` | Saat yüzeyi | Komutlar WatchLink üzerinden iPhone akışına gider |
| `Tests/` | Core davranış regresyonu | Deterministik, izole |
| `UITests/` | Kritik kullanıcı akış smoke | Flaky senaryolar quarantine edilmez, düzeltilir |

---

## 3. Mevcut boyut sinyalleri

| Dosya | Satır | Sinyal |
|---|---:|---|
| `Core/BleConnection.swift` | 1740 | P0 bölünme adayı |
| `Core/Networking/ToggAPI.swift` | 1034 | P1 endpoint bölünmesi |
| `App/DashboardView.swift` | 246 | Bölünmüş, ViewModel çıkarımı kaldı |
| `App/DashboardView+Bluetooth.swift` | büyük | BLE UI/handler yoğun; ayrıştırma adayı |
| `App/ToqdasApp.swift` | büyük | GarageModel monoliti içerir |

---

## 4. Hedef yapı (aşamalı)

```text
ToqdasIOS/
├── App/
│   ├── AppEntry/
│   │   ├── ToqdasApp.swift
│   │   └── DIContainer.swift
│   ├── Navigation/
│   └── Features/
│       ├── Dashboard/
│       │   ├── DashboardView.swift
│       │   ├── DashboardViewModel.swift
│       │   ├── ProximityViewModel.swift
│       │   └── Components/
│       ├── Auth/
│       ├── Vehicle/
│       ├── Charging/
│       ├── Climate/
│       ├── Voice/
│       ├── KeySharing/
│       └── Settings/
├── Core/
│   ├── Networking/
│   │   ├── APIClient.swift
│   │   ├── ToggAPIClient.swift
│   │   └── Endpoints/
│   ├── BLE/
│   │   ├── BLEService.swift            # veya Protocols altında
│   │   ├── BleConnection.swift         # facade
│   │   ├── BleTransport.swift
│   │   ├── BleAuthService.swift
│   │   └── BleCommandService.swift
│   ├── Policies/
│   ├── Stores/
│   ├── Models/
│   ├── Voice/
│   ├── Key/
│   └── Utilities/
├── Shared/
├── Widget/
├── Watch/
├── Tests/
├── UITests/
└── docs/architecture/
```

**Geçiş notu:** Bu yapı hedeftir; dosya taşırken Xcode target membership, SPM path ve import'lar güncellenmelidir.

---

## 5. Adlandırma ve yerleşim kuralları

| Tip | Konum | Ad |
|---|---|---|
| SwiftUI View | `App/Features/<Feature>/` | `*View.swift` |
| ViewModel | `App/Features/<Feature>/` | `*ViewModel.swift` |
| Policy | `Core/Policies/` veya mevcut Core kökü (geçişte) | `*Policy.swift` |
| Store | `Core/Stores/` veya mevcut Core kökü | `*Store.swift` |
| Protocol | `Core/Protocols/` | `*Service.swift`, `*Client.swift` |
| Test | `Tests/` | `*Tests.swift` |

---

## 6. Bağımlılık sınırları

```mermaid
flowchart LR
    App --> Core
    App --> Shared
    Widget --> Shared
    Watch --> Shared
    Tests --> Core
    UITests --> App
    Core -.X.-> App
    Widget -.X.-> CoreBLE[CoreBluetooth/BLE command]
```

**Yasaklar:**
- Core, App/View tiplerini import etmez.
- Widget/Watch, CoreBluetooth ile komut göndermez.
- View, ToggAPI response parse etmez; model/use-case katmanı yapar.

---

## 7. Doküman yerleşimi

| Dizin | Amaç |
|---|---|
| `docs/architecture/` | Mimari genel bakış, kararlar, bağımlılıklar, geçiş, test, yapı |
| `Docs/` | Ürün/kullanıcı/geliştirici dokümanları (mevcut repo standardı) |
| `specs/` | Feature plan, screen map, traceability |

Not: Repoda hem `Docs/` hem `docs/` mevcut; mimari çıktılar kullanıcı isteğiyle `docs/architecture/` altına yazılmıştır. Tekilleştirme ayrı bir temizlik adımıdır.