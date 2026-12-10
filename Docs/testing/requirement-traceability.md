# Toqdas iOS — Requirement Traceability

**Tarih:** 23.11.2026  
**Kaynak:** `specs/traceability.md`, `specs/feature-plan.md`

| Requirement | Feature | Test Seviyesi | Otomasyon | Durum | Kanıt |
|---|---|---|---|---|---|
| US-PRX-002/003/004 | Proximity guard/reverify/cooldown | Unit | Evet | Pass | `ProximityAutomationTests`, SPM 660/0 içinde |
| US-CMD-001/002 | Komut kapısı/feedback | Unit | Evet | Pass | `BLECommandPolicyTests`, `VehicleCommandStatusTests` |
| US-REL-* | BLE reconnect/watchdog | Unit | Evet | Pass | `BleReconnectPolicyTests`, `BleStatusWatchdogTests` |
| US-AUTH/KEY-* | Anahtar/sertifika | Unit | Evet | Pass | `Key*Tests`, `Certificate*Tests` |
| AC-VPH-01..08 | F-VEH-05 Araç Fotoğrafı | Unit | Evet (store) | Pass | `VehiclePhotoStoreTests` 6/6 |
| AC-VPH-01..03 | F-VEH-05 UI akışı | UI Manual/Not Run | Hayır | Not Run | PhotosPicker/device UI; bu turda XCUITest eklenmedi |
| AC-VPH-06 | Fotoğraf local-only (bulut yok) | Code review | Kısmi | Pass (kod) | `VehiclePhotoStore` local dosya; ağ çağrısı yok |
| AC-VPH-07 | VIN/PII log yok | Code review | Kısmi | Pass (kod) | Store log yok; ToggAPI debug log kaldırıldı |
| UI smoke/critical flows | Dashboard/Login/Command | XCUITest | Evet (mevcut) | Not Run bu tur | `UITests/*` mevcut, çalıştırılmadı |

## Kapsam Özeti

- **SPM unit kapsamı:** 660 test, 0 fail.
- **F-VEH-05 store kapsamı:** otomatik; UI picker akışı manuel doğrulama gerektirir.
- **Bilinmeyen/Not Run:** XCUITest suite, saha proximity/cam, Android F0/F1.
