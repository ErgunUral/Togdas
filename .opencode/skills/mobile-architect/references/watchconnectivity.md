# WatchConnectivity

## WCSession lifecycle

```swift
WCSession.default.delegate = self
WCSession.default.activate()
```

- `activationState == .activated` kontrol et.
- `isPaired` (iOS) ve `isWatchAppInstalled` (iOS) kontrol et.
- `isCompanionAppInstalled` (watchOS) kontrol et.

## İletişim yöntemleri

| Yöntem | Kullanım | Arka plan | Kuyruk |
|---|---|---|---|
| `sendMessage` | Canlı mesaj | Hayır | Hayır |
| `updateApplicationContext` | Son durum | Evet | Evet (son) |
| `transferUserInfo` | Kuyruklanmış mesaj | Evet | Evet (FIFO) |
| `transferFile` | Dosya transferi | Evet | Evet |

## Reachability

- `isReachable`: Karşı taraf uygulaması etkileşimli/ön plandayken `true`.
- Arka planda `false` **normaldir**, kopma değildir.
- `applicationContext` arka planda teslim edilir.
- `transferUserInfo` kuyruklanır, arka planda teslim edilir.

## Toqdas WatchLink

- `WatchLink`: tek instance, `@StateObject` / `@ObservedObject`.
- `publish(snapshot:)`: iPhone'dan snapshot yayınlar.
- `publish(names:)`: araç adları yayınlar.
- `request(_:)`: saatte komut isteği.
- `requestRefresh()`: saatte veri yenileme isteği.
- `accept(_:)`: saatte context kabul.
- `cache(_:)`: saatte cache.
- `flush()`: iPhone'da context gönder.

## Senkronizasyon kuralları

1. iPhone snapshot yayınlar, saat kabul eder.
2. Saat snapshot'ı cache'ler.
3. Saat komut isteği gönderir, iPhone işler.
4. iPhone sonucu kuyruklanmış kanaldan döner.
5. Complication VIN'siz kopya alır.

## Veri tazeliği

- Watch snapshot: 45 sn eski sayılır.
- Complication: 1 saat eski sayılır.
- `telemetryAge`: iPhone'dan gelen yaş + elapsed.
- `displayStale`: 45 sn üstü.

## WatchConnectivity test

Simulator'da WCSession test etmek zor. Fiziksel cihaz gerekir.

1. iPhone ve Watch eşleştir.
2. Her iki uygulamayı yükle.
3. iPhone'da uygulamayı aç, veri publish et.
4. Saatte uygulamayı aç, snapshot'ı kontrol et.
5. iPhone'u arka plana al, saatte "iPhone arka planda" mesajını kontrol et.
6. iPhone'u öne al, saatte verinin güncellendiğini kontrol et.

## Yaygın hatalar

| Hata | Neden | Çözüm |
|---|---|---|
| "Watch app is not installed" | Saat uygulaması kurulu değil | Saatte uygulamayı aç |
| "WCSession not activated" | Aktivasyon tamamlanmadı | `activationDidCompleteWith` bekle |
| "Message delivery failed" | Canlı kanal yok | `isReachable` kontrol et, `transferUserInfo` kullan |
| "Application context not delivered" | Session aktif değil | `updateApplicationContext` öncesi `activationState` kontrol et |
| "Duplicate message" | Aynı mesaj iki kez işleniyor | ID ile dedupe |
| "Stale watch data" | Snapshot güncellenmedi | `receivedApplicationContext` kontrol et, refresh iste |