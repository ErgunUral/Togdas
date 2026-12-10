# Toqdas iOS — Test Cases

**Tarih:** 23.11.2026

## Format

`Test ID | Feature | Requirement | Level | Type | Priority | Preconditions | Steps | Expected | Automation`

## Seçili Kritik Senaryolar

| Test ID | Feature | Requirement | Level | Type | P | Preconditions | Steps | Expected | Automation |
|---|---|---|---|---|---|---|---|---|---|
| TC-VPH-001 | Vehicle Photo | AC-VPH-01/04 | Unit | Positive | P1 | Geçici dizin store | `savePhotoData` sonra `loadPhotoData` | Aynı veri döner | Automated (`VehiclePhotoStoreTests`) |
| TC-VPH-002 | Vehicle Photo | AC-VPH-05 | Unit | Positive | P1 | Geçerli VIN+data | `removePhoto` | Dosya silinir, `hasPhoto=false` | Automated |
| TC-VPH-003 | Vehicle Photo | AC-VPH-08/PII | Unit | Negative/Security | P1 | Geçersiz VIN `!!!`, `""` | save/remove çağır | `invalidVIN` hatası, URL nil | Automated |
| TC-VPH-004 | Vehicle Photo | AC-VPH-04 | Unit | Negative | P2 | Boş Data | `savePhotoData(Data(), vin)` | `encodingFailed` | Automated |
| TC-VPH-005 | Vehicle Photo | AC-VPH-08 | Unit | Boundary | P1 | `abc/123` ve `ABC_123` | İki VIN’e kaydet | Sanitizasyon aynı dosya adına map eder; davranış deterministik | Automated |
| TC-VPH-006 | Vehicle Photo | AC-VPH-08 | Unit | Isolation | P1 | İki farklı VIN | A/B kaydet, A sil | B etkilenmez | Automated |
| TC-VPH-007 | Vehicle Photo | AC-VPH-01/02/03 | UI | Positive | P2 | Dashboard vehicle tab | Fotoğraf ekle/değiştir/kaldır | Kart güncellenir, placeholder döner | Not Run (PhotosPicker UI) |
| TC-CMD-001 | Command Gate | US-CMD-001 | Unit | Decision Table | P0 | READY+taze telemetri | Komut gönder | Kapı geçer | Automated (mevcut) |
| TC-PRX-001 | Proximity | US-PRX-* | Unit | State Transition | P1 | RSSI örnekleri | near/far geçişleri | Eşik+marj+dwell uygulanır | Automated (mevcut) |
| TC-BLE-001 | BLE Reconnect | US-REL-* | Unit | Error Guessing | P1 | Kopma senaryosu | reconnect policy | Backoff/budget kuralları | Automated (mevcut) |

## Notlar

- F-VEH-05 UI picker akışı sistem bileşeni olduğu için otomasyonu kırılgan; manuel/smoke doğrulaması önerilir.
- Kapsanmayan gereksinimler için "Not Run" veya "Manual" açıkça belirtilir.
