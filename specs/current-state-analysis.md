# Toqdas iOS / watchOS — mevcut durum analizi

**Tarih:** 25.11.2026  
**Kapsam:** Kod envanteri. Yeni özellik iddiası değildir.  
**Kaynak:** `App/`, `Core/`, `Watch/`, `Widget/`, `Shared/`, `specs/feature-plan.md`

## 1. Mimari

Modüler monolit. `Core/` saf iş kuralları ve SPM testleri. `App/` SwiftUI. `Watch/` ve `Widget/` salt gösterim artı iPhone köprüsü. `Shared/WatchLink.swift` WCSession kanalı.

Bağımlılık yönü: App/Watch/Widget → Core. Watch araca BLE açmaz. Komut iPhone üzerinden gider.

## 2. Ekran ve modüller

| Yüzey | Dosya | İş |
|---|---|---|
| Giriş | `App/LoginView.swift` | Togg ID oturumu |
| Garaj | `App/ToqdasApp.swift` | Araç listesi, seçim |
| Pano | `App/DashboardView*.swift` | Araç / Enerji / Bakım / Hesap |
| Komutlar | `App/CommandView.swift` | Kilit, bagaj, tanı |
| Yakınlık | `App/ProximityViewModel.swift`, `Core/Proximity*.swift` | Ölçüm, guard, otomasyon |
| Klima | `App/ClimateViewModel.swift` | Durum ve komut |
| Şarj | `App/DashboardView+Charging.swift` | Canlı oturum, hedef, bütçe, EPDK |
| Ses | `App/VoiceSheet.swift` | Kapalı komut kümesi, cihaz içi tanıma |
| Saat | `Watch/ToqdasWatchApp.swift` | Snapshot, komut isteği |
| Widget | `Widget/ToqdasWidget.swift` | Salt okunur |
| Complication | `Watch/Widget/ToqdasWatchWidget.swift` | Dört aile, VIN'siz |

## 3. Doğrulanmış iş kuralları

- Komut kapısı: BLE READY + imzalı telemetri 15 sn'den taze. Kuyruk ve otomatik retry yok.
- ACK fiziksel sonuç değildir. "Hazır" yalnız `powerState == 4`.
- Yakınlık açması `ProximityCycleGuard` ister: bu döngüde teyitli uzaklaşma, sonra yeni yaklaşma.
- Guard bellekte durur. Oturum yenilenince sıfırlanır. Bu, 25.11 20:37 açmasının gitmemesinin kod karşılığıdır.
- Arka plan yakınlığı `ProximityDetectionMonitor`: algılar, komut göndermez.
- Widget ve complication komut göndermez. Complication VIN taşımaz.
- Ses: LLM komut yürütmez. `requiresOnDeviceRecognition`. Kayıt saklanmaz.
- Eksik değer `—` olur. Gerçek 0 korunur.

## 4. iOS ve saat entegrasyonu

`WatchLink` application context ile snapshot yayınlar. `reachable` yalnız karşı uygulama etkileşimliyken doğrudur. Bu kopma değildir. iPhone `toqdas.watch.sync.v1` yazar. App UI bu kaydı göstermez. 25.11 20:38 logu: `Watch app is not installed`.

## 5. Mevcut yetenekler, yeni sayılmayacaklar

Giriş, garaj, BLE anahtar, kilit/aç/bagaj/cam, yakınlık, geofence, klima, şarj gözlemi ve hedefi, EPDK istasyonları, sürüş istatistiği, bakım, bildirim merkezi, sesli komut, Shortcuts kilit/bagaj, salt okunur Siri durum/harcama, widget, saat, complication, yerel araç fotoğrafı, anahtar keşfi ve paylaşımı, tanı dışa aktarma, senaryo rehberi, tema ve yoğunluk.

`specs/feature-plan.md` özeti bu katalog için 64 feature kaydı tutar. Bu sayı yeni keşif değildir.

## 6. Doğrulanmış boşluklar

| Boşluk | Kanıt | Sınıf |
|---|---|---|
| Cycle guard oturum yenilenince unutuluyor | `ProximityViewModel.requireFreshProximityCycle`, 25.11 log | İyileştirme |
| Geçersiz kalibrasyon gerekçesi sürekli görünmüyor | Anahtar `calibration.isValid` değilse kapalı | İyileştirme |
| Saat kurulum hatası UI'da yok | `WatchLink.noteSync`, App'te gösterim yok | Yeni yüzey |
| Live Activity yok | `ActivityKit` referansı yok | Yeni, POC |
| Son komut için salt okunur Shortcut yok | `ShortcutAction` yalnız kilit/bagaj | Yeni, mevcut store |
| Arka planda kapı komutu yok | `ProximityDetectionMonitor` | Desteklenmez |
| Android ön plan servisi yok | iOS kısıtı | Desteklenmez |

## 7. Güvenlik, performans, erişilebilirlik

Güvenlik: anahtar Keychain, sertifika yenileme, onarım kilidi, komut onayı. Performans: snapshot throttle, zayıf sinyal backoff, widget yenileme aralığı. Erişilebilirlik: VoiceOver etiketleri kısmen var. Saat Dynamic Type manuel doğrulanmadı.
