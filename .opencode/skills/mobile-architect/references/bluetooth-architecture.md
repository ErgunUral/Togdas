# Bluetooth architecture

## Core Bluetooth

- `CBCentralManager`: BLE tarama ve bağlantı.
- `CBPeripheral`: araç BLE servisi.
- `CBCharacteristic`: veri okuma/yazma.
- `CBService`: servis gruplandırma.

## Bağlantı yaşam döngüsü

1. **Tarama:** `scanForPeripherals`.
2. **Bağlantı:** `connect(to:)`.
3. **Keşif:** `discoverServices`, `discoverCharacteristics`.
4. **Kimlik doğrulama:** sertifika sunumu.
5. **Hazır:** komut kapısı açık.
6. **Kopma:** `peripheralDidDisconnect`.
7. **Yeniden bağlanma:** backoff + reconnect.

## Sinyal kalitesi

- RSSI: -30 (güçlü) ile -100 (zayıf) dBm.
- GATT RSSI: `readRSSI()` ile anlık okuma.
- Tarama RSSI: advertisement'dan.
- Zayıf sinyal: < -85 dBm.
- Güçlü sinyal: > -60 dBm.

## Yakınlık mimarisi

- RSSI tabanlı yaklaşma/uzaklaşma.
- Kalibrasyon: yakın ve uzak örnek.
- Eşik marjı: ±7 dB.
- Uzaklaşma: 4 ardışık örnek + dwell süresi.
- Tek biletleme: `ProximityCycleGuard`.
- Otomatik kapanma: 1-1440 dk.

## Bağlantı güvenliği

- Sertifika tabanlı kimlik doğrulama.
- Phone key: Keychain'de P-256 anahtar.
- `checkPhoneRelation` → `claimCar` → `createCertificate`.
- Araç doğrulama anahtarı sertifikanın içinde.
- Onarım kilidi: `PairingRepairStore`.

## Reconnect politikası

- Backoff: 2 sn → 4 sn → 8 sn (üst 30 sn).
- Zayıf sinyal: ×2 backoff, üst 60 sn.
- Derin zayıf (5+): 120 sn cooldown.
- Reconnect budget: tek tip.
- `BleStatusWatchdog`: bağlantı izleme.

## Arka plan kısıtları

- iOS: `bluetooth-central` background mode.
- Arka planda BLE tarama sınırlı.
- Arka planda komut gönderilmez.
- `ProximityDetectionMonitor`: yalnız algılama, komut yok.

## BLE test

- Simulator'da BLE desteklenmez.
- Fiziksel cihaz gerekir.
- `BleSessionQuality`: oturum kalitesi kaydı.
- `BLEDiagnosticReport`: tanı raporu.