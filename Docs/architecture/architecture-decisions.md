# Toqdas iOS — Architecture Decisions (ADR)

**Proje:** ToqdasIOS
**Tarih:** 21.11.2026

---

## ADR-001: Native Swift/SwiftUI (cross-platform değil)

**Durum:** Kabul edildi
**Tarih:** Proje başlangıcı

### Bağlam
Mobil uygulama geliştirme için React Native, Flutter veya native seçenekleri değerlendirildi.

### Karar
Native Swift/SwiftUI (iOS) + Kotlin (Android) seçildi.

### Gerekçe
- BLE dijital anahtar (CoreBluetooth) native API gerektirir.
- Widget (WidgetKit), Watch (watchOS), Siri Shortcuts native entegrasyon.
- Yakınlık otomasyonu (RSSI, background BLE) platforma özgü.
- Performans ve güvenlik (Keychain, SecKey) native seviyede.
- Cross-platform framework'ler BLE/Widget/Watch desteği sınırlı.

### Sonuç
İki ayrı native kod tabanı (iOS Swift, Android Kotlin). Paylaşılan mantık (policy'ler) manuel parite ile korunur.

---

## ADR-002: Core modülü SPM ile izole

**Durum:** Kabul edildi
**Tarih:** 2026-11-12

### Bağlam
Birim testlerin CI'da çalışabilmesi ve UI'dan bağımsız geliştirme için Core modülü ayrıştırılmalı.

### Karar
`Core/` dizini Swift Package (ToqdasCore) olarak tanımlandı. `App/` Core'u import eder.

### Gerekçe
- `swift test` ile CLI'da birim test çalıştırılabilir.
- UI değişiklikleri Core testlerini etkilemez.
- Dependency yönü doğru: App → Core (tek yönlü).

### Sonuç
Core 87 dosya, 654 test. App katmanı Core'a bağımlı, Core App'a bağımlı değil.

---

## ADR-003: Policy deseni (saf değer tipleri)

**Durum:** Kabul edildi
**Tarih:** 2026-11-12

### Bağlam
İş kuralları (komut kapısı, yeniden bağlanma, sesli komut, yakınlık) UI'dan bağımsız test edilebilir olmalı.

### Karar
Karar mantığı `enum`/`struct` olarak saf değer tiplerinde (`BleReconnectPolicy`, `BLECommandPolicy`, `VoiceCommandPolicy`, `ProximityCycleGuard` vb.).

### Gerekçe
- Deterministik: `now: Date` parametresi ile test edilebilir.
- UI ince tüketici: view yalnızca policy sonucunu gösterir.
- Yeniden kullanılabilir: Watch/Widget aynı policy'leri kullanabilir.

### Sonuç
10+ policy struct/enum. Toplam 100+ birim test yalnızca policy'ler için.

---

## ADR-004: Komut kapısı (READY + taze telemetri)

**Durum:** Kabul edildi
**Tarih:** 2026-11-14

### Bağlam
Araç komutları (kilit, bagaj, cam) fiziksel etki üretir; yanlış zamanda gönderilmesi güvenlik riski.

### Karar
Her komut `BLECommandPolicy.rejection()` kapısından geçer:
- Link READY olmalı.
- İmzalı telemetri mevcut olmalı.
- Telemetri 15 sn içinde taze olmalı.
- Kilit komutu için kilit durumu bilinmeli (`isLocked != nil`).

### Gerekçe
- Eski telemetri ile komut gönderilmez (güvenlik).
- ACK ≠ fiziksel sonuç; yalnız telemetri doğrular.

### Sonuç
`commandsReady` computed property UI'da düğmeleri pasif yapar. Komut spam'i 10 sn cooldown ile engellenir.

---

## ADR-005: Yakınlık otomasyonu (tek bilet + 30 sn guard)

**Durum:** Kabul edildi
**Tarih:** 2026-11-16

### Bağlam
iOS'ta RSSI tabanlı otomatik kilit/açma; yanlış tetikleme riski yüksek.

### Karar
- Yaklaşma: tek bilet (bir yaklaşımda yalnız bir açma).
- Uzaklaşma: 4 ardışık örnek + 8 sn (balanced) dwell.
- 30 sn belirsizlik guard'ı: geçersiz ölçüm bileti iptal eder.
- Yeni açma için teyitli uzaklaşma + yeni yaklaşma gerekli.

### Gerekçe
- Android .57 paritesi (resmi uygulama davranış).
- RSSI gürültüsü (±10 dBm) ile flap engelleme.
- Güvenlik: otomatik kilitleme yalnız kapılar kapalıyken.

### Sonuç
`ProximityCycleGuard`, `ProximityGate` (8 test). Eşik marjı ±7 (14 dB ölü bant).

---

## ADR-006: ACK ≠ fiziksel sonuç (dürüstlük kuralı)

**Durum:** Kabul edildi
**Tarih:** 2026-11-14

### Bağlam
Araç ACK gönderir ama fiziksel etki üretmeyebilir (kapı açık, servis modu, zayıf sinyal).

### Karar
- "Başarılı" iddiası yazılmaz.
- "Doğrulandı" (telemetri ile) / "Doğrulanamadı" (ACK var, telemetri gelmedi) / "Doğrulama yok" (ACK yok).
- `VehicleCommandStatus.verified: Bool?` (nil = doğrulama yok).

### Gerekçe
- Kullanıcı güveni: yanlış "başarılı" mesajı güvenlik riski.
- Telemetri tek doğru kaynak.

### Sonuç
`LockAckNarration`, `VehicleCommandStatus`, `VehicleCommandStatusStore`. Widget/saat senkronu.

---

## ADR-007: iOS'ta cepte otomatik komut yok (RSSI timer kısıtı)

**Durum:** Kabul edildi
**Tarih:** 2026-11-17

### Bağlam
iOS arka planda RSSI polling timer'ı askıya alır. Resmi Android uygulaması FGS ile cepte otomatik kilit yapar.

### Karar
- iOS'ta cepte otomatik kilit/aç yok.
- Yalnızca geofence (opt-in) ve `bluetooth-central` uyanmaları.
- Yakınlık otomasyonu yalnız uygulama ön planda + BLE bağlıyken.

### Gerekçe
- iOS kısıtı (background timer suspension).
- Android ile parite değil (bilinçli farklılık).

### Sonuç
`ProximityDetectionMonitor` yalnız izleme yapar (arka planda komut göndermez). `ProximityPowerGate` güç durumu kontrolü.

---

## ADR-008: Cam komutu darbe dizisi (8 × 1.2 sn)

**Durum:** Kabul edildi
**Tarih:** 2026-11-18

### Bağlam
Araç tek cam komutunu "basılı tut" gibi işler; cam yalnız kısa mesafe hareket eder.

### Karar
- Tek dokunuşta 8 darbe gönderilir (1.2 sn arayla).
- Darbeler makbuz üretmez ("Son komut" ilk kullanıcı komutunda kalır).
- Cam konumu telemetride yok → fiziksel sonuç doğrulanamaz.

### Gerekçe
- Saha gözlemi: tek dokunuş kısa adım, tekrarlayınca cam tamamen kapanır.
- Resmi APK: `windowsOpen`=6, `windowsClose`=7 doğrulandı.

### Sonuç
`BleConnection.pulseWindows()`. `windowPulseTask` ile iptal edilebilir.

---

## ADR-009: Yakınlık eşikleri (kalibrasyon tabanlı)

**Durum:** Kabul edildi (güncellendi 2026-11-21)
**Tarih:** 2026-11-19

### Bağlam
RSSI tabanlı yakın/uzak algılama; gürültü (±10 dBm) ile flap riski.

### Karar
- Kalibrasyon: yakın/uzak ölçüm (min 14 dB fark).
- Eşik marjı: balanced ±7 (14 dB ölü bant).
- Uzaklaşma: 4 ardışık örnek + 8 sn dwell.
- Otomatik açmadan sonra 32 sn'de tekrar açma (araç kendi kilitlerse).
- 90 sn kilitleme grace (kapı açılırsa biter).

### Gerekçe
- Saha kanıtı: −76 dBm yaklaşma, 5 sn sonra −84 dBm uzaklaşma → flap.
- Araç 30 sn'de kendi kilitler (kapı açılmazsa).
- Telefon yakındayken araç kendi kendine kilit açar (pasif giriş).

### Sonuç
`ProximityCalibration`, `ProximityGate`, `ProximityCycleGuard`, `AutoUnlockReverifyPolicy`.

---

## ADR-010: Swift 6 uyumluluğu (aşamalı)

**Durum:** Planlandı
**Tarih:** 2026-11-21

### Bağlam
Proje Swift 5.0 ile derleniyor (tools 5.9). Swift 6 strict concurrency mevcut kodu etkiler.

### Karar
- Aşamalı geçiş: önce `-strict-concurrency=complete` ile derleme.
- `@unchecked Sendable` (2 yer) ve `nonisolated` kullanımını düzelt.
- `Sendable` conformance ekle (gerekli tipler).

### Gerekçe
- Büyük bang-for-buck: concurrency hataları derleme zamanında yakalanır.
- Mevcut kodda `@MainActor` izolasyonu zaten kullanılıyor.

### Sonuç
Planlandı, henüz uygulanmadı.

---

## ADR-011: Test stratejisi (Core SPM + XCUITest)

**Durum:** Kabul edildi
**Tarih:** 2026-11-12

### Bağlam
Birim testlerin CI'da çalışabilmesi ve UI'dan bağımsız geliştirme.

### Karar
- Core: SPM test target (654 birim test).
- App: XCUITest (14 test) — UI smoke.
- App birim test hedefi: Xcode GUI (henüz yok).

### Gerekçe
- `swift test` ile CLI'da hızlı test.
- Policy'ler deterministik (`now: Date` parametresi).
- Mock/stub ile izole test.

### Sonuç
Core test coverage iyi; App katmanı test edilemez (0 birim test). Hedef: App birim test target'ı ekleme.

---

## ADR-012: Android paritesi (Garajm)

**Durum:** Devam ediyor
**Tarih:** 2026-11-18

### Bağlam
Android'de resmi uygulama (1.0.24.57) cepte otomatik kilit+aç (FGS) yapar. iOS'ta bu yok.

### Karar
- Garajm: F0 (GATT, komutsuz) tamamlandı.
- F1 (sertifika → challenge → PHONE_PROOF → READY) kodlanacak.
- F2 (kilit/aç komutları), F3 (yakınlık otomasyonu), F4 (sesli komut).
- Her faz araç başında doğrulanmadan sonrakine geçilmez.

### Gerekçe
- Resmi uygulama örneği (decompiled APK) referans.
- GATT portu (buluttan kilit/aç yok, yalnız `SendClimateControlCommand`).

### Sonuç
F0 kodu hazır, araç doğrulaması bekliyor. F1–F4 planlandı.

---

## Özet tablo

| ADR | Konu | Durum |
|---|---|---|
| 001 | Native Swift/SwiftUI | Kabul |
| 002 | Core SPM izolasyonu | Kabul |
| 003 | Policy deseni | Kabul |
| 004 | Komut kapısı | Kabul |
| 005 | Yakınlık otomasyonu | Kabul |
| 006 | ACK ≠ fiziksel sonuç | Kabul |
| 007 | Cepte otomatik komut yok | Kabul |
| 008 | Cam darbe dizisi | Kabul |
| 009 | Yakınlık eşikleri | Kabul (güncellendi) |
| 010 | Swift 6 uyumluluğu | Planlandı |
| 011 | Test stratejisi | Kabul |
| 012 | Android paritesi | Devam ediyor |
EOF
echo "written"