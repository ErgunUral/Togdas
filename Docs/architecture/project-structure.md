# Toqdas iOS — Project Structure

**Proje:** ToqdasIOS
**Tarih:** 21.11.2026

---

## 1. Mevcut yapı

```
ToqdasIOS/
├── Package.swift                    # SPM: ToqdasCore + ToqdasCoreTests
├── Toqdas.xcodeproj/               # Xcode projesi
├── App/                            # 37 Swift dosyası (UI + iş mantığı)
│   ├── ToqdasApp.swift             # @main, GarageModel, WindowGroup
│   ├── DashboardView.swift         # Ana dashboard (3.997 satır)
│   ├── Dashboard/                  # 8 alt tip (Faz A)
│   ├── CommandView.swift           # BLE komutları + tanı
│   ├── LoginView.swift             # Giriş
│   ├── LoginCoordinator.swift      # OAuth
│   ├── ToggAPI.swift               # Backend client (1.034 satır)
│   ├── BleAuth.swift               # BLE kimlik
│   ├── BleLinkCoordinator.swift    # BLE yaşam döngüsü
│   ├── ... (37 dosya)
├── Core/                           # 87 Swift dosyası (SPM)
│   ├── BleConnection.swift         # BLE transport (1.740 satır)
│   ├── BLEProtocol.swift           # Protokol kodları
│   ├── ToggAPI? (taşınacak)
│   ├── *Policy.swift               # İş kuralları
│   ├── *Store.swift                # Kalıcı veri
│   ├── Proximity*.swift            # Yakınlık (8 dosya)
│   ├── Voice*.swift                # Ses (6 dosya)
│   ├── Key*.swift                  # Anahtar (9 dosya)
│   ├── Watch*.swift                # Saat (6 dosya)
│   └── ...
├── Shared/                         # 3 dosya (iOS + watchOS)
├── Widget/                         # 1 dosya (WidgetKit)
├── Watch/                          # 2 dosya (watchOS)
├── Tests/                          # 83 dosya (654 birim test)
├── UITests/                        # 11 dosya (14 UI test)
├── Docs/                           # 25+ doküman
├── specs/                          # Feature plan, screen map, traceability
├── docs/architecture/              # Mimari dokümanlar (bu dizin)
├── build/                          # Build çıktıları
└── playwright/                     # Web test (node_modules)
```

---

## 2. Hedef yapı (Faz 0–6 sonrası)

```
ToqdasIOS/
├── Package.swift                   # Multi-target SPM
├── Toqdas.xcodeproj/
├── App/                            # Application entry + DI
│   ├── ToqdasApp.swift
│   ├── DIContainer.swift
│   ├── Navigation/
│   │   └── AppRouter.swift
│   └── GarageModel.swift
├── Features/                       # Feature modülleri
│   ├── Auth/
│   │   ├── LoginView.swift
│   │   ├── LoginViewModel.swift
│   │   └── LoginCoordinator.swift
│   ├── Dashboard/
│   │   ├── DashboardView.swift     # < 500 satır
│   │   ├── DashboardViewModel.swift
│   │   └── Components/            # 8+ alt tip
│   ├── Vehicle/
│   ├── Proximity/
│   ├── Charging/
│   ├── Climate/
│   ├── Voice/
│   ├── KeySharing/
│   ├── Maintenance/
│   ├── Diagnostics/
│   └── Settings/
├── Core/                           # SPM (testli çekirdek)
│   ├── Models/                     # Veri modelleri
│   │   ├── Vehicle.swift
│   │   ├── BleTelemetry.swift
│   │   └── ...
│   ├── Networking/                 # API client (ToggAPI taşındı)
│   │   ├── APIClient.swift         # Protocol
│   │   ├── ToggAPIClient.swift     # Implementation
│   │   └── Endpoints/             # Domain bazlı endpoint'ler
│   ├── BLE/                        # BLE modülü
│   │   ├── BleTransport.swift
│   │   ├── BleAuthService.swift
│   │   ├── BleCommandService.swift
│   │   └── BleConnection.swift     # Facade
│   ├── Policies/                   # İş kuralları
│   ├── Stores/                     # Kalıcı veri
│   ├── Utilities/                  # Formatlama, hata
│   └── Protocols/                  # DI protokolleri
├── DesignSystem/                   # Tema, renk, tipografi, bileşenler
├── Shared/                         # iOS + watchOS ortak
├── Widget/                         # WidgetKit
├── Watch/                          # watchOS
├── Tests/                          # Birim test (Core + App)
├── UITests/                        # UI smoke test
├── Docs/                           # Kullanıcı dokümanları
├── specs/                          # Feature plan, screen map, traceability
├── docs/architecture/              # Mimari dokümanlar
└── build/                          # Build çıktıları (gitignored)
```

---

## 3. Dosya adlandırma kuralları

| Tür | Pattern | Örnek |
|---|---|---|
| View | `*View.swift` | `DashboardView.swift` |
| ViewModel | `*ViewModel.swift` | `DashboardViewModel.swift` |
| Model | `*.swift` (PascalCase) | `Vehicle.swift` |
| Policy | `*Policy.swift` | `BLECommandPolicy.swift` |
| Store | `*Store.swift` | `VehicleCommandStatusStore.swift` |
| Service | `*Service.swift` | `EPDKStationService.swift` |
| Protocol | `*Protocol.swift` veya `*Service.swift` (protocol) | `APIClient.swift` |
| Test | `*Tests.swift` | `ProximityAutomationTests.swift` |

---

## 4. Dizin kuralları

- **Feature dizinleri:** `Features/<FeatureName>/` — view, viewmodel, model, test bir arada.
- **Core alt modülleri:** `Core/<Domain>/` — Models, Networking, BLE, Policies, Stores, Utilities.
- **Paylaşılan kod:** `Shared/` — iOS + watchOS ortak (koşullu derleme).
- **Platform spesifik:** `Widget/`, `Watch/` — ayrı target'lar.

---

## 5. Import kuralları

| Katman | Import edebilir | Import edemez |
|---|---|---|
| Core | Foundation, CoreBluetooth, Security | SwiftUI, UIKit, Combine (mümkünse) |
| App | Core, Shared, SwiftUI, Combine, UIKit | — |
| Shared | Foundation | SwiftUI, UIKit |
| Widget | Shared, WidgetKit | App, Core (doğrudan) |
| Watch | Shared, WatchKit | App, Core (doğrudan) |

---

## 6. Dosya boyutu kuralları

| Tür | Maksimum satır | Aşılırsa |
|---|---|---|
| View | 300 | Alt view'lere böl |
| ViewModel | 200 | Use case'lere böl |
| Service/Client | 300 | Domain bazlı alt sınıflar |
| Policy/Store | 150 | Tek sorumluluk prensibi |
| Test | 300 | Test gruplarına böl |

---

## 7. Git yapısı

- **Branch:** `main` (tek branch, trunk-based).
- **Commit formatı:** Türkçe, kısa, anlamlı (ör. "Kapı açma/kapanma: yakınlık eşiği düzeltmesi").
- **Build dizinleri:** `build/` (gitignored), tek klasör.
- **DerivedData:** `~/Library/Developer/Xcode/DerivedData` (sistem).

---

## 8. Doküman yapısı

```
docs/
├── architecture/           # Mimari dokümanlar (bu dizin)
│   ├── architecture-overview.md
│   ├── module-dependencies.md
│   ├── architecture-decisions.md
│   ├── migration-plan.md
│   ├── testing-strategy.md
│   └── project-structure.md
├── *.md                    # Kullanıcı dokümanları (Mimari, Surum, Proje-Degerlendirme, ...)
specs/
├── feature-plan.md         # Feature listesi
├── screen-map.md           # Ekran haritası
└── traceability.md         # İzlenebilirlik matrisi
```

---

## 9. Kontrol listesi (yeni dosya eklerken)

1. [ ] Doğru dizine yerleştirildi (App/Features/, Core/<Domain>/)
2. [ ] Adlandırma kuralına uygun
3. [ ] Import kurallarına uygun
4. [ ] Dosya boyutu sınırı aşılmadı
5. [ ] Test yazıldı (en az happy path)
6. [ ] Preview eklendi (View ise)
7. [ ] Accessibility label eklendi (View ise)
8. [ ] Dark mode / Dynamic Type test edildi (View ise)
EOF
echo "written"