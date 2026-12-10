# Toqdas iOS — Test Execution Report

**Tarih:** 23.11.2026

## Çalıştırılan Komutlar

| Komut | Sonuç |
|---|---|
| `swift test --filter VehiclePhotoStoreTests --no-parallel` | **PASS** — 6 test, 0 failure |
| `swift test --no-parallel` | **PASS** — 660 test, 0 failure, 0 unexpected |
| `xcodebuild -project Toqdas.xcodeproj -scheme Toqdas -configuration Debug -destination 'platform=iOS Simulator,id=74A815FB-9E0D-4259-ADDC-49DF02AF950C' -derivedDataPath build-sim build` | **BUILD SUCCEEDED** |

## Çalıştırılmayan / Kısıtlı

| Alan | Durum | Neden |
|---|---|---|
| `ToqdasUITests` (XCUITest) | Not Run | Bu turda UI koşumu çalıştırılmadı; simülatör/UI stabilizasyonu ayrıca planlanmalı |
| `ToqdasTests` Xcode hedefi | Not Run bu tur | Önceki yeşil baz 16/16; bu turda SPM + Xcode build doğrulandı |
| Saha proximity/cam/eşik | Not Run | Araç erişimi gerekli |
| Android F0/F1 saha | Not Run | Kullanıcı kararıyla hariç |

## Yeni Testler

- `Tests/VehiclePhotoStoreTests.swift` — 6 test: round-trip, missing remove, invalid VIN, empty data, sanitization/collision, VIN isolation.

## Hatalar / Gözlemler

- F-VEH-05 `VehiclePhotoCard` ilk taslakta `DSCard/DSFont` kullandığı için Xcode build kırılmıştı; mevcut DS/ToggTheme API ile düzeltildi, build yeşil.
- Geçici `ToggAPI.vehicles()` debug logu kaldırıldı (PII-safe ama gereksiz).
- pbxproj duplicate build file uyarıları pre-existing; build engellemiyor.

## Risk Değerlendirmesi

- **Düşük**: VehiclePhotoStore local-only, VIN sanitizasyonu testli.
- **Orta**: PhotosPicker UI akışı otomatik XCUITest ile doğrulanmadı.
- **Orta**: Tam UI regresyonu bu turda koşulmadı.
