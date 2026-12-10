# Regression Report

**Tarih:** 25.11.2026

## Etkilenen testler

| Test | Sonuç | İlişkili Feature |
|---|---|---|
| ProximityCycleGuardStoreTests | 4/4 passed | IMP-PRX-03 |
| ProximityCycleGuardTests (mevcut) | passed | IMP-PRX-01 |
| SPM tam suite | 664/0 passed | Tümü |

## Regresyon riskleri

- Guard kalıcılığı: UserDefaults okuma/yazma. Test edildi.
- Sheet modifier geri yükleme: build başarılı, UI testi yapılmadı.
- watchSyncStatusCard: UserDefaults okuma. Test edilmedi (UI).
- deviceDiagnosticsCard: BLEDiagnosticStore okuma. Test edilmedi (UI).
- LastCommandIntent: VehicleCommandStatusStore okuma. Test edilmedi (Unit).