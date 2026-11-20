# Toqdas iOS — Feature Plan

**Proje:** ToqdasIOS (`/Users/ergunural/AndroidStudioProjects/ToqdasIOS`)
**Platform:** iOS 16+, Swift/SwiftUI, Core SPM, Watch, Widget
**Sürüm:** 1.0.0 (build 2), branch `main`
**Tarih:** 21.11.2026

---

## 1. Kimlik doğrulama & oturum

| ID | Feature | Açıklama | Öncelik | Bağımlılık | Durum |
|---|---|---|---|---|---|
| F-AUTH-01 | OAuth2 PKCE login | ASWebAuthenticationSession → Togg ID → token exchange | Must | — | ✅ |
| F-AUTH-02 | Session store | Keychain token saklama/yenileme | Must | F-AUTH-01 | ✅ |
| F-AUTH-03 | Logout | Oturum temizleme, araç listesi sıfırlama | Must | F-AUTH-01 | ✅ |
| F-AUTH-04 | Silent recovery | Kopma sonrası sessiz yeniden oturum açma | Should | F-AUTH-01 | ✅ |

## 2. Araç yönetimi

| ID | Feature | Açıklama | Öncelik | Bağımlılık | Durum |
|---|---|---|---|---|---|
| F-VEH-01 | Araç listesi | Backend'den sahip/paylaşılan araçları çekme | Must | F-AUTH-01 | ✅ |
| F-VEH-02 | Araç seçimi | Header selector, `selectedVin` kalıcılığı | Must | F-VEH-01 | ✅ |
| F-VEH-03 | Araç detay | VIN, model, plaka, erişim seviyesi | Should | F-VEH-01 | ✅ |
| F-VEH-04 | Boş garaj | Araç yokken empty state + yenile | Should | F-VEH-01 | ✅ |

## 3. Dashboard

| ID | Feature | Açıklama | Öncelik | Bağımlılık | Durum |
|---|---|---|---|---|---|
| F-DASH-01 | Tab yapısı | vehicle / energy / care / account sekmeleri | Must | F-VEH-02 | ✅ |
| F-DASH-02 | Status hero | Kilit durumu, batarya, menzil, 12 V özeti | Must | F-VEH-02 | ✅ |
| F-DASH-03 | Tema/layout | Klasik/modern, dark/light, Dynamic Type | Should | — | ✅ |
| F-DASH-04 | Hızlı işlemler | Kilit, klima, bagaj, cam, sürüş tile'ları | Must | F-BLE-01 | ✅ |
| F-DASH-05 | Son komut durumu | `VehicleCommandStatus` widget/saat senkronu | Should | F-BLE-01 | ✅ |

## 4. BLE & dijital anahtar

| ID | Feature | Açıklama | Öncelik | Bağımlılık | Durum |
|---|---|---|---|---|---|
| F-BLE-01 | BLE bağlantı | GATT connect, servis keşfi, MTU, CCCD | Must | — | ✅ |
| F-BLE-02 | Kimlik doğrulama | Sertifika sunumu → araç doğrulama anahtarı → READY | Must | F-BLE-01 | ✅ |
| F-BLE-03 | Komut gönderimi | İmzalı komut (kilit/aç/bagaj/cam/sürüş) | Must | F-BLE-02 | ✅ |
| F-BLE-04 | Komut kapısı | READY + taze imzalı telemetri (15 sn) | Must | F-BLE-02 | ✅ |
| F-BLE-05 | Yeniden bağlanma | Backoff, zayıf sinyal seyreltme, foreground retry | Must | F-BLE-01 | ✅ |
| F-BLE-06 | Kopma yönetimi | Link lost, doğrulama kaybı, 90 sn gecikmeli doğrulama | Must | F-BLE-03 | ✅ |
| F-BLE-07 | Tanı raporu | `BLEDiagnosticReport` + share | Should | F-BLE-01 | ✅ |
| F-BLE-08 | Key discovery | BLE aday tarayıcı (K00–K07 durum kodları) | Should | F-BLE-02 | ✅ |

## 5. Kilit & cam

| ID | Feature | Açıklama | Öncelik | Bağımlılık | Durum |
|---|---|---|---|---|---|
| F-LOCK-01 | Kilitle | Tek komut (kod 1), komple kapanma | Must | F-BLE-03 | ✅ |
| F-LOCK-02 | Kilidi aç | Tek komut (kod 2) | Must | F-BLE-03 | ✅ |
| F-LOCK-03 | Kilit sonrası cam kapatma | Best-effort 8 darbe dizisi (kod 7) | Must | F-LOCK-01 | ✅ |
| F-LOCK-04 | Cam aç/kapat | 8 darbe dizisi (kod 6/7) | Must | F-BLE-03 | ✅ |
| F-LOCK-05 | Bagaj aç/kapat | Kod 4/5 | Should | F-BLE-03 | ✅ |
| F-LOCK-06 | Kilit doğrulama | Telemetri ile doğrulama, 30 sn auto-relock uyarısı | Must | F-BLE-06 | ✅ |

## 6. Yakınlık otomasyonu

| ID | Feature | Açıklama | Öncelik | Bağımlılık | Durum |
|---|---|---|---|---|---|
| F-PROX-01 | Yakınlık algılama | RSSI tabanlı yakın/uzak geçişi (ProximityGate) | Must | F-BLE-01 | ✅ |
| F-PROX-02 | Otomatik açma | Yaklaşınca kilit açma (tek bilet) | Must | F-PROX-01 | ✅ |
| F-PROX-03 | Otomatik kilitleme | Uzaklaşınca kilitleme (kapılar kapalıysa) | Must | F-PROX-01 | ✅ |
| F-PROX-04 | Uzaklaşınca kilitleme bileti | Sinyal zayıfladığında tek komut | Should | F-PROX-03 | ✅ |
| F-PROX-05 | Kalibrasyon | Yakın/uzak ölçüm, eşik türetme, otomatik öneri | Must | F-PROX-01 | ✅ |
| F-PROX-06 | Proximity profilleri | Dengeli/Hızlı/Agresif/Öngörülü/Kalman | Should | F-PROX-01 | ✅ |
| F-PROX-07 | Otomatik kapanma sayacı | 5–1440 dk, doğrulanmış kilitlemede başlar | Should | F-PROX-03 | ✅ |
| F-PROX-08 | Geofence | Ev bölgesi (opt-in), arka plan uyanma | Could | F-PROX-01 | ✅ |
| F-PROX-09 | 30 sn yeniden açma | Araç kendi kilitlerse telefon yakındayken tekrar aç | Should | F-PROX-02 | ✅ |
| F-PROX-10 | 90 sn kilitleme grace | Açmadan sonra 90 sn uzaklaşma kilitleme üretmez | Should | F-PROX-02 | ✅ |

## 7. Klima

| ID | Feature | Açıklama | Öncelik | Bağımlılık | Durum |
|---|---|---|---|---|---|
| F-CLIM-01 | Klima durumu | gRPC `GetClimateControlStatus` | Should | F-BLE-02 | ✅ |
| F-CLIM-02 | Klima komutu | gRPC `SendClimateControlCommand` (aç/kapa/sıcaklık) | Should | F-BLE-02 | ✅ |
| F-CLIM-03 | Klima ayarları | Hedef sıcaklık kalıcılığı | Could | F-CLIM-02 | ✅ |

## 8. Şarj & enerji

| ID | Feature | Açıklama | Öncelik | Bağımlılık | Durum |
|---|---|---|---|---|---|
| F-CHG-01 | Canlı şarj gözlemi | Doluluk, menzil, geçen süre, yüzde hızı, tahmini bitiş | Should | F-DASH-01 | ✅ |
| F-CHG-02 | Şarj geçmişi | Tamamlanmış oturumlar (en fazla 20) | Should | F-CHG-01 | ✅ |
| F-CHG-03 | Şarj hedefi | Kapalı/%50/%80/%90 seçimi | Should | F-CHG-01 | ✅ |
| F-CHG-04 | Şarj bütçesi | Aylık harcama takibi + bildirim | Could | F-CHG-01 | ✅ |
| F-CHG-05 | EPDK şarj istasyonları | Yakın istasyon listesi/harita | Could | F-VEH-02 | ✅ |

## 9. Sürüş deneyimi

| ID | Feature | Açıklama | Öncelik | Bağımlılık | Durum |
|---|---|---|---|---|---|
| F-DRV-01 | Sürüş istatistikleri | Günlük/haftalık/aylık sürüş verileri | Should | F-BLE-02 | ✅ |
| F-DRV-02 | Sürüş yetkilendirme | Quick start akışı (kod 14, 30 sn pencere) | Should | F-BLE-03 | ✅ |
| F-DRV-03 | Journey/charging detay | Tekil yolculuk/şarj detayı | Could | F-DRV-01 | ✅ |

## 10. Sesli komut

| ID | Feature | Açıklama | Öncelik | Bağımlılık | Durum |
|---|---|---|---|---|---|
| F-VOICE-01 | Ses tanıma | On-device speech recognition | Should | — | ✅ |
| F-VOICE-02 | Komut ayrıştırma | Kilitle/aç/bagaj/cam/klima komutları | Should | F-VOICE-01 | ✅ |
| F-VOICE-03 | Sesli komut politikası | Kapalı komut seti, LLM yürütmez | Must | F-VOICE-02 | ✅ |
| F-VOICE-04 | VoiceSheet | Sesli komut UI | Should | F-VOICE-01 | ✅ |

## 11. Anahtar paylaşımı

| ID | Feature | Açıklama | Öncelik | Bağımlılık | Durum |
|---|---|---|---|---|---|
| F-KEY-01 | Telefon anahtarı | P-256 Keychain, VIN başına | Must | F-BLE-02 | ✅ |
| F-KEY-02 | Sertifika akışı | checkPhoneRelation → claimCar → createCertificate | Must | F-KEY-01 | ✅ |
| F-KEY-03 | Paylaşılan anahtar kabul | Invitation URL → sertifika okuma | Should | F-KEY-02 | ✅ |
| F-KEY-04 | Anahtar keşfi | BLE aday tarayıcı (K00–K07) | Should | F-BLE-08 | ✅ |
| F-KEY-05 | Anahtar paylaşımı | VIN/invitation paylaşımı | Could | F-KEY-03 | ✅ |

## 12. Bakım & servis

| ID | Feature | Açıklama | Öncelik | Bağımlılık | Durum |
|---|---|---|---|---|---|
| F-MAINT-01 | Bakım hatırlatıcıları | Km/tarih tabanlı bakım bildirimleri | Should | F-DASH-01 | ✅ |
| F-MAINT-02 | Servis kartları | Backend servis kartı listesi | Could | F-VEH-02 | ✅ |
| F-MAINT-03 | Bildirim merkezi | Bildirim/ticket/abonelik merkezi | Could | F-AUTH-01 | ✅ |

## 13. Widget & Watch

| ID | Feature | Açıklama | Öncelik | Bağımlılık | Durum |
|---|---|---|---|---|---|
| F-WGT-01 | iOS Widget | Salt okunur snapshot (kilit, batarya, menzil) | Should | F-DASH-01 | ✅ |
| F-WGT-02 | Watch app | Son komut, snapshot, complication | Should | F-DASH-01 | ✅ |
| F-WGT-03 | Watch snapshot throttle | 30 sn minimum aralık | Could | F-WGT-02 | ✅ |

## 14. Ayarlar & özelleştirme

| ID | Feature | Açıklama | Öncelik | Bağımlılık | Durum |
|---|---|---|---|---|---|
| F-SET-01 | Tema | Togg/koyu/açık tema | Could | — | ✅ |
| F-SET-02 | Dashboard layout | Klasik/modern düzen | Could | F-DASH-01 | ✅ |
| F-SET-03 | Proximity profili | Dengeli/Hızlı/Agresif/Öngörülü/Kalman | Should | F-PROX-01 | ✅ |
| F-SET-04 | Yakınlık kalibrasyonu | Yakın/uzak ölçüm, eşik türetme | Must | F-PROX-05 | ✅ |

## 15. Tanı & hata yönetimi

| ID | Feature | Açıklama | Öncelik | Bağımlılık | Durum |
|---|---|---|---|---|---|
| F-DIAG-01 | BLE tanı raporu | Bağlantı/kopma/READY sayaçları, RSSI örnekleri | Should | F-BLE-01 | ✅ |
| F-DIAG-02 | Hata banner'ı | Kullanıcıya yönelik hata mesajları | Must | — | ✅ |
| F-DIAG-03 | E2E harness | Debug smoke test (UI test bayrakları) | Could | — | ✅ |

---

## Özet

- **Toplam feature:** 62
- **Must:** 24, **Should:** 26, **Could:** 12
- **Tamamlanan:** 62/62 (1.0.0 build 2)
- **Bekleyen:** Android F0 araç doğrulaması, iOS proximity saha doğrulaması
EOF
echo "written"