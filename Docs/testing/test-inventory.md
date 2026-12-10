# Toqdas iOS — Test Inventory

**Tarih:** 23.11.2026

## Özet

| Kapsam | Değer |
|---|---:|
| SPM test dosyası (`Tests/*.swift`) | 84 |
| SPM test sonucu | 660 passed, 0 failed (`swift test --no-parallel`) |
| Xcode UI test dosyası (`UITests/*.swift`) | 12 |
| Xcode `ToqdasTests` hedefi | Var; son bilinen baz 16/16 (önceki tur), bu turda tekrar koşulmadı |
| Xcode `ToqdasUITests` hedefi | Var; bu turda koşulmadı |

## Yeni/Değişen (bu tur)

| Dosya | Seviye | Durum | Kapsam |
|---|---|---|---|
| `Tests/VehiclePhotoStoreTests.swift` | Unit (SPM) | 6/6 Passed | VIN sanitizasyonu, save/load/remove, boş veri, geçersiz VIN, VIN izolasyonu |

## Modül Bazlı Envanter (özet)

| Modül | Temsilci testler | Durum |
|---|---|---|
| Proximity | `ProximityAutomationTests`, `ProximitySettingsTests`, `ProximityPowerGateTests`, `ProximityCycleGuardTests` | Yeşil (SPM) |
| BLE/Komut | `BLECommandPolicyTests`, `BLECommandReceiptTests`, `BLETransportTests`, `BleReconnectPolicyTests`, `BleTimeoutPolicyTests` | Yeşil (SPM) |
| Klima | `ClimateControlUseCaseTests`, `ClimatePresetTests`, `ClimateSettingsTests`, `ClimateStatusTests` | Yeşil (SPM) |
| Store/Persistence | `VehicleCommandStatusTests`, `BLECommandHistoryStoreTests`, `CloudSnapshotStoreTests`, `VehiclePhotoStoreTests` | Yeşil (SPM) |
| Dashboard/VM | `DashboardPriorityEngineTests`, `DashboardViewModel*Tests`, `DashboardCustomizationTests` | Yeşil (SPM) |
| Anahtar/Sertifika | `KeyDiscoveryPolicyTests`, `KeyIdentityTests`, `KeySharingTests`, `CertificateLifecycleTests` | Yeşil (SPM) |
| Watch/Widget | `WatchSnapshot*`, `WatchAction*`, `WidgetRefreshPolicyTests` | Yeşil (SPM) |
| UI Smoke/A11y | `ToqdasSmokeTests`, `ToqdasAccessibilityTests`, `ToqdasFlowTests`, `ToqdasCommandTests` | Not Run bu tur |

## Boşluklar

- F-VEH-05 için UI/PhotosPicker akışı XCUITest ile doğrulanmadı (sistem picker bağımlılığı).
- ToggAPI/network integration mock kapsamı sınırlı.
- `ToqdasUITests` bu turda koşulmadı; cihaz/simülatör koşumunda doğrulanmalı.
