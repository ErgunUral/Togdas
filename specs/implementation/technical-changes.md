# Teknik değişiklikler

**Tarih:** 25.11.2026

## IMP-PRX-02: Geçersiz kalibrasyon gerekçesi görünür

- **Dosya:** `App/DashboardView+Bluetooth.swift`
- **Değişiklik:** `proximityCard`'da kalibrasyon geçersizse turuncu uyarı etiketi eklendi.
- **Etki:** UI değişikliği. Mimari değişiklik yok.

## IMP-PRX-01: Yakınlık döngüsü guard kalıcılığı

- **Dosya:** `Core/ProximityCycleGuard.swift`, `App/ProximityViewModel.swift`
- **Değişiklik:** `ProximityCycleGuard` Codable yapıldı. `cycleGuardStore` eklendi. Init'de load, mutation'larda save.
- **Etki:** Guard durumu oturum yenilenmesinde korunur.

## IMP-PRX-03: ProximityCycleGuard kalıcılığı

- **Dosya:** `Core/ProximityCycleGuardStore.swift`, `App/ProximityViewModel.swift`
- **Değişiklik:** Yeni store oluşturuldu. `save/load/clear` metodları.
- **Etki:** Guard durumu UserDefaults'a yazılır/okunur.

## FD-WCH-01: Saat kurulum durumu

- **Dosya:** `App/DashboardView+Body.swift`
- **Değişiklik:** `watchSyncStatusCard` eklendi. `toqdas.watch.sync.v1` okunur.
- **Etki:** UI değişikliği. Mimari değişiklik yok.

## FD-DIAG-01: Cihaz içi tanı özeti

- **Dosya:** `App/DashboardView+Body.swift`
- **Değişiklik:** `deviceDiagnosticsCard` eklendi. `BLEDiagnosticStore.load()` okunur.
- **Etki:** UI değişikliği. Mimari değişiklik yok.

## FD-SIRI-01: Son komut salt okunur intent

- **Dosya:** `App/ReadOnlyIntents.swift`, `App/CarShortcuts.swift`
- **Değişiklik:** `LastCommandIntent` eklendi. `ToqdasShortcuts`'a kaydedildi.
- **Etki:** Yeni AppIntent. Mimari değişiklik yok.