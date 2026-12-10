# Mevcut özellik envanteri

**Tarih:** 25.11.2026  
**Kaynak:** `specs/feature-plan.md`, kaynak kod envanteri

## Mevcut 64 özellik özeti

### Kimlik ve oturum (4)
F-AUTH-01..04: OAuth2 PKCE, Session store, Logout, Silent recovery

### Araç yönetimi (5)
F-VEH-01..05: Araç listesi, seçim, detay, boş garaj, araç fotoğrafı

### Dashboard (5)
F-DASH-01..05: Tab yapısı, Status hero, Tema/layout, Hızlı işlemler, Son komut durumu

### BLE ve dijital anahtar (8)
F-BLE-01..08: BLE bağlantı, kimlik doğrulama, komut gönderimi, komut kapısı, yeniden bağlanma, kopma yönetimi, tanı raporu, anahtar keşfi

### Kilit ve cam (5)
F-LOCK-01..05: Kilitle, aç, kilit sonrası cam kapatma, cam aç/kapat, bagaj

### Proximity (10)
F-PROX-01..10: Profil, kalibrasyon, otomasyon, guard, auto-off, deferred lock, geofence, background algılama, proximity command notice, latency meter

### Klima (3)
F-CLIM-01..03: Durum, komut, sıcaklık uygulama

### Şarj (5)
F-CHG-01..05: Durum, canlı oturum, bütçe, hedef, EPDK istasyonları

### Sürüş (3)
F-DRV-01..03: Sürüş deneyimi, hızlı çalıştır, sürüş istatistikleri

### Bakım (3)
F-MAINT-01..03: Bakım hatırlatıcıları, servis kartları, bildirim merkezi

### Ses (4)
F-VOICE-01..04: Sesli komut ayrıştırma, politika, VoiceSheet, cihaz içi tanıma

### Widget ve Watch (3)
F-WGT-01..03: iOS Widget, Watch app, Watch snapshot throttle

### Ayarlar (4)
F-SET-01..04: Tema, dashboard layout, proximity profili, kalibrasyon

### Tanı (3)
F-DIAG-01..03: BLE tanı raporu, hata banner, E2E harness

### Anahtar (3)
F-KEY-01..03: Anahtar keşfi, paylaşımı, sertifika

### Keşif (EPIC-WUI-01)
Watch UI görsel yenileme planı

### Keşif (EPIC-DIS-01)
Ürün keşfi ve iyileştirme planı (5 yeni + 3 iyileştirme)

## Mevcut yetenekler (yeni sayılmayacaklar)

- Giriş, garaj, BLE anahtar, kilit/aç/bagaj/cam
- Yakınlık, geofence, klima, şarj gözlemi ve hedefi
- EPDK istasyonları, sürüş istatistikleri, bakım, bildirim merkezi
- Sesli komut, Shortcuts kilit/bagaj, salt okunur Siri durum/harcama
- Widget, saat, complication, yerel araç fotoğrafı
- Anahtar keşfi ve paylaşımı, tanı dışa aktarma
- Senaryo rehberi, tema ve yoğunluk

## Mevcut boşluklar

| Boşluk | Kanıt |
|---|---|
| Guard kalıcılığı | `ProximityCycleGuard` bellekte, oturum yenilenince sıfırlanır |
| Geçersiz kalibrasyon gerekçesi | Anahtar kapalıysa sürekli gösterilmiyor |
| Saat kurulum durumu UI'da yok | `WatchLink.noteSync` sessizce kaydediyor |
| Live Activity yok | `ActivityKit` referansı yok |
| Son komut salt okunur intent yok | `ShortcutAction` yalnız kilit/bagaj |
| Arka planda kapı komutu yok | `ProximityDetectionMonitor` komut göndermez |
| Android FGS taşınamaz | Platform kısıtı |
