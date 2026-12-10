# Background execution

## iOS arka plan kısıtları

- Arka plan çalışması sınırlıdır.
- `UIApplication` lifecycle: active, inactive, background, suspended.
- Arka plana geçişte `didEnterBackground` notification.
- Öne gelince `willEnterForeground` notification.

## Background modes

- `bluetooth-central`: BLE merkez modu.
- `location`: Konum servisi.
- `fetch`: Background fetch.
- `remote-notification`: Push notification.
- `processing`: Background processing.

## Toqdas background modes

- `bluetooth-central`: BLE bağlantısı korunur.
- `location`: Geofence otomasyonu.

## Arka plan davranışları

| Özellik | Ön planda | Arka planda |
|---|---|---|
| BLE bağlantısı | Aktif | Korunur (bluetooth-central) |
| BLE tarama | Aktif | Sınırlı |
| Yakınlık komutu | Gönderilir | Gönderilmez |
| Yakınlık algısı | Aktif | Yalnız algılama |
| Watch snapshot | Yayınlanır | Kuyruklanır |
| Widget yenileme | Aktif | Kuyruklanır |
| Bildirim | Aktif | Aktif |

## BackgroundTasks

- `BGAppRefreshTask`: periyodik yenileme.
- `BGProcessingTask`: arka plan işleme.
- Sistem tarafından zamanlanır.
- Kesin zamanlama garantisi yok.

## WatchConnectivity background

- `applicationContext`: arka planda teslim edilir.
- `transferUserInfo`: kuyruklanır, arka planda teslim edilir.
- `sendMessage`: canlı kanal gerekir (arka planda çalışmaz).

## Arka plan güvenlik

- Arka planda araç komutu gönderilmez.
- `ProximityDetectionMonitor`: yalnız algılama, komut yok.
- Bildirim: arka planda düşer.
- Geofence: bölgeye girince/çıkınca uygulama uyanır.

## Android vs iOS

| Özellik | Android | iOS |
|---|---|---|
| Arka plan servisi | Foreground Service | Background mode |
| Sürekli RSSI | Servis açık | Sınırlı |
| Komut gönderimi | Arka planda mümkün | Yalnız ön planda |
| Konum | Arka plan izni | Background mode |
| Uyanma | Guaranteed | Sistem yönetir |

Android Foreground Service yaklaşımını doğrudan iOS'a taşımaya çalışma. iOS platform kısıtlamalarına uy.