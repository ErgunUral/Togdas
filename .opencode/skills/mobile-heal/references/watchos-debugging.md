# watchOS debugging

## WatchConnectivity (WCSession)

### Aktivasyon

```swift
WCSession.default.delegate = self
WCSession.default.activate()
```

- `activationState == .activated` kontrol et.
- `isPaired` (iOS) ve `isWatchAppInstalled` (iOS) kontrol et.
- `isCompanionAppInstalled` (watchOS) kontrol et.

### Reachability

- `isReachable`: Karşı taraf uygulaması etkileşimli/ön plandayken `true`.
- Arka planda `false` **normaldir**, kopma değildir.
- `applicationContext`: Kuyruklanır, arka planda teslim edilir.
- `sendMessage`: Canlı kanal gerekir, hata yönetimi zorunlu.
- `transferUserInfo`: Kuyruklanır, arka planda teslim edilir.

### Yaygın hatalar

| Hata | Neden | Çözüm |
|---|---|---|
| "Watch app is not installed" | Saat uygulaması kurulu değil | Saatte uygulamayı aç |
| "WCSession not activated" | Aktivasyon tamamlanmadı | `activationDidCompleteWith` bekle |
| "Message delivery failed" | Canlı kanal yok | `isReachable` kontrol et, `transferUserInfo` kullan |
| "Application context not delivered" | Session aktif değil | `updateApplicationContext` öncesi `activationState` kontrol et |
| "Duplicate message" | Aynı mesaj iki kez işleniyor | ID ile dedupe |
| "Stale watch data" | Snapshot güncellenmedi | `receivedApplicationContext` kontrol et, refresh iste |

### WatchLink kuralları (Toqdas)

- `WatchLink` tek instance olmalı (iOS'ta `ToqdasApp`, watchOS'ta `WatchGarageView`).
- `reachable` yalnız ön planda true. Arka plan normaldir.
- `applicationContext` arka planda teslim edilir.
- `transferUserInfo` kuyruklanır, arka planda teslim edilir.
- `sendMessage` canlı kanal gerekir.
- Snapshot throttle: önemli alanlar anında geçer, diğerleri 30 sn'de bir.
- Complication verisi VIN'siz yazılır.

## watchOS debugging

### Simulator

```bash
xcodebuild -project <P>.xcodeproj -scheme ToqdasWatch -destination 'generic/platform=watchOS Simulator' build
```

### Cihaz

```bash
xcodebuild -project <P>.xcodeproj -scheme ToqdasWatch -destination 'id=<WATCH_UDID>' -allowProvisioningUpdates build
xcrun devicectl device install app --device <WATCH_UDID> <app-path>
```

### Watch plist çekme

```bash
xcrun devicectl device copy from -d <WATCH_UDID> --source /Library/Preferences/<bundle>.plist --domain-type appDataContainer --domain-identifier <bundle> -u mobile --destination <local-path>
```

### Watch diagnostics

- `toqdas.watch.diagnostics.v1`: saat tarafı olay günlüğü (40 olay, 160 karakter).
- `toqdas.watch.sync.v1`: eşitleme durumu (outcome, installed, paired, reachable, activation).
- `toqdas.watch.snapshot.v1`: son snapshot cache.
- Complication: `toqdas.watch.complication.snapshot.v1` (VIN'siz).

### Yaygın watchOS hataları

| Hata | Neden | Çözüm |
|---|---|---|
| "Watch app is not installed" | Saat uygulaması kurulu değil | Saatte uygulamayı aç |
| "Complication stale" | Snapshot 1 saatten eski | iPhone'da snapshot publish et |
| "Reachability flapping" | iPhone arka plan/ön plan geçişi | Reachable'ı kopma sayma, applicationContext kullan |
| "Duplicate snapshot" | Throttle bypass çalışmıyor | Important fingerprint kontrol et |
| "WCSession activation failed" | Session delegate atanmadı | `WCSession.default.delegate = self` kontrol et |
| "Message not delivered" | Canlı kanal yok | `isReachable` kontrol et, `transferUserInfo` kullan |

### watchOS lifecycle

- `scenePhase == .active`: uygulama ön planda.
- `scenePhase == .inactive`: geçiş durumu.
- `scenePhase == .background`: arka plan.
- `onAppear`: uygulama açıldığında.
- `onChange(of: scenePhase)`: durum değişikliğinde.

### watchOS performans

- TimelineView: periyodik güncelleme için.
- Complication: timeline provider ile veri sağla.
- Battery: gereksiz ağ isteği yapma.
- Memory: watchOS'ta sınırlı bellek; büyük veri yükleme.

### WatchConnectivity test

Simulator'da WCSession test etmek zor. Fiziksel cihaz gerekir.

1. iPhone ve Watch eşleştir.
2. Her iki uygulamayı yükle.
3. iPhone'da uygulamayı aç, veri publish et.
4. Saatte uygulamayı aç, snapshot'ı kontrol et.
5. iPhone'u arka plana al, saatte "iPhone arka planda" mesajını kontrol et.
6. iPhone'u öne al, saatte verinin güncellendiğini kontrol et.