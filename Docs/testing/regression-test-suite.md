# Toqdas iOS — Regression Test Suite

**Tarih:** 23.11.2026

## Kapsam

Mevcut davranış regresyonları: BLE/komut, proximity, klima, store kalıcılığı, dashboard öncelik/ViewModel, watch/widget, F-VEH-05 store.

## Regresyon Seti

| ID | Alan | Risk | Otomasyon | Son Durum |
|---|---|---|---|---|
| REG-001 | BLE reconnect/backoff/watchdog | P0 | Unit | Pass |
| REG-002 | Komut kapısı + receipt phase | P0 | Unit | Pass |
| REG-003 | Proximity threshold/marj/cooldown/reverify | P1 | Unit | Pass |
| REG-004 | VehicleCommandStatus bildirim dedupe | P1 | Unit | Pass |
| REG-005 | Dashboard priority/ViewModel state | P1 | Unit | Pass |
| REG-006 | Climate ViewModel/use case | P1 | Unit | Pass |
| REG-007 | Store persistence (UserDefaults/file) | P1 | Unit | Pass |
| REG-008 | F-VEH-05 VIN izolasyonu/sanitizasyon | P1 | Unit | Pass |
| REG-009 | Navigation/critical UI flows | P1 | XCUITest | Not Run bu tur |
| REG-010 | Accessibility smoke | P2 | XCUITest | Not Run bu tur |

## Çalıştırma

```bash
swift test --no-parallel
```

XCUITest regresyonu simülatör/Xcode erişimiyle çalıştırılmalı; bu turda Not Run.
