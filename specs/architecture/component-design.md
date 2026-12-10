# Component design

**Tarih:** 25.11.2026

## View katmanı

- `DashboardView`: Ana ekran, tab bar, sheet yönetimi.
- `CommandView`: Komut gönderimi, onay.
- `ProximityCalibrationSheet`: Kalibrasyon UI.
- `ScenarioGuideSheet`: Senaryo rehberi.
- `VehiclePhotoCard`: Araç fotoğrafı.
- `WatchGarageView`: Saat ana ekranı.

## ViewModel katmanı

- `DashboardViewModel`: tab, telemetry, error state.
- `ProximityViewModel`: yakınlık state ve mantığı.
- `ClimateViewModel`: klima state ve API.

## Core katmanı

- `BleConnection`: BLE bağlantı, komut.
- `ProximityGate`: yaklaşma/uzaklaşma kararı.
- `ProximityCycleGuard`: tek bilet guard.
- `ProximityCycleGuardStore`: guard kalıcılığı.
- `ProximityAutoCalibrationSuggester`: kalibrasyon önerisi.
- `AutoUnlockReverifyPolicy`: yeniden doğrulama.
- `BLECommandPolicy`: komut kapısı.
- `LockVerificationPolicy`: doğrulama penceresi.
- `ToggAPI`: REST/gRPC client.

## Service katmanı

- `NotificationPoster`: bildirim gönderimi.
- `EPDKStationService`: EPDK API.
- `WatchLink`: WCSession köprüsü.