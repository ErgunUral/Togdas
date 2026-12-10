# Değiştirilen dosyalar

**Tarih:** 25.11.2026

## Yeni dosyalar

| Dosya | Açıklama |
|---|---|
| `Core/ProximityCycleGuardStore.swift` | Guard kalıcılığı store |
| `Tests/ProximityCycleGuardStoreTests.swift` | 4 birim test |

## Güncellenen dosyalar

| Dosya | Değişiklik |
|---|---|
| `App/DashboardView+Bluetooth.swift` | IMP-PRX-02: geçersiz kalibrasyon gerekçesi sürekli görünür; IMP-PRX-01/03: guard reset cycleGuardStore.clear |
| `App/ProximityViewModel.swift` | IMP-PRX-01/03: cycleGuardStore property, init'de load, mutation'larda save |
| `App/DashboardView+Body.swift` | FD-WCH-01: watchSyncStatusCard; FD-DIAG-01: deviceDiagnosticsCard |
| `App/ReadOnlyIntents.swift` | FD-SIRI-01: LastCommandIntent eklendi |
| `App/CarShortcuts.swift` | FD-SIRI-01: LastCommandIntent shortcut kaydı |
| `Toqdas.xcodeproj/project.pbxproj` | ProximityCycleGuardStore.swift target membership (iOS + Watch) |