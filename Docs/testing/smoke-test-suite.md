# Toqdas iOS — Smoke Test Suite

**Tarih:** 23.11.2026

## Amaç

Kritik yolun çalıştığını hızlı doğrulamak: açılış, dashboard, BLE durum görünürlüğü, komut kapısı, yerel store temel davranışı.

## Smoke Seti

| ID | Alan | Tür | Otomasyon | Son Durum |
|---|---|---|---|---|
| SMK-001 | Uygulama açılış/dashboard yükleme | XCUITest | Evet | Not Run bu tur |
| SMK-002 | BLE hazır değilken komut kapısı | Unit | Evet | Pass (SPM) |
| SMK-003 | Komut receipt/history temel akışı | Unit | Evet | Pass (SPM) |
| SMK-004 | Proximity ayarları varsayılan/kalıcılık | Unit | Evet | Pass (SPM) |
| SMK-005 | F-VEH-05 yerel fotoğraf save/load/remove | Unit | Evet | Pass (6/6) |
| SMK-006 | Watch snapshot/widget refresh temel policy | Unit | Evet | Pass (SPM) |

## Çalıştırma

```bash
swift test --no-parallel
# UI smoke:
xcodebuild test -project Toqdas.xcodeproj -scheme Toqdas \
  -destination 'platform=iOS Simulator,id=74A815FB-9E0D-4259-ADDC-49DF02AF950C' \
  -derivedDataPath build-sim -only-testing:ToqdasUITests/ToqdasSmokeTests
```
