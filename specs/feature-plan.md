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
| F-VEH-05 | Araç fotoğrafı | VIN başına yerel fotoğraf seç/göster/kaldır | Should | F-VEH-02 | ⬜ |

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

## 16. Araç fotoğrafı (F-VEH-05)

### Epic
- **EPIC-VPH-01:** Kullanıcı, seçili aracına kendi fotoğrafını ekleyip dashboard'da görebilsin.

### User stories

| ID | Story | Öncelik | Tahmin |
|---|---|---|---|
| US-VPH-01 | Araç sahibi olarak, galerimden seçtiğim fotoğrafı aracıma atamak istiyorum; böylece dashboard'da aracımı tanırım. | Should | S |
| US-VPH-02 | Araç sahibi olarak, atadığım fotoğrafı dashboard/araç kartında görmek istiyorum. | Should | S |
| US-VPH-03 | Araç sahibi olarak, atadığım fotoğrafı kaldırıp varsayılan görsele dönmek istiyorum. | Could | S |
| US-VPH-04 | Birden fazla aracım varsa, her aracın fotoğrafı kendi VIN'ine bağlı kalmalı. | Should | S |

### Kabul kriterleri (Given/When/Then)

| ID | Story | Given | When | Then | Test türü |
|---|---|---|---|---|---|
| AC-VPH-01 | US-VPH-01 | Kullanıcı signed-in, bir araç seçili | "Araç fotoğrafı seç" aksiyonunu tetikler ve PhotosPicker'dan görsel seçer | Fotoğraf VIN'e bağlı kaydedilir, kartta görünür, başarı geri bildirimi verilir | Unit + UI |
| AC-VPH-02 | US-VPH-01 | Kullanıcı fotoğraf seçimini iptal eder | Picker kapatılır | Mevcut fotoğraf/değişiklik yok, hata yok | UI |
| AC-VPH-03 | US-VPH-02 | VIN için kayıtlı fotoğraf var | Dashboard vehicle tab açılır | VehicleVisualCard/hero alanında kayıtlı fotoğraf gösterilir | UI/Snapshot |
| AC-VPH-04 | US-VPH-02 | VIN için kayıtlı fotoğraf yok | Dashboard vehicle tab açılır | Mevcut varsayılan görsel/placeholder korunur; boş kırık alan yok | UI |
| AC-VPH-05 | US-VPH-03 | VIN için kayıtlı fotoğraf var | Kullanıcı "Fotoğrafı kaldır" der | Fotoğraf store'dan silinir, varsayılan görsele dönülür | Unit + UI |
| AC-VPH-06 | US-VPH-04 | Kullanıcı A aracına fotoğraf atadı, B aracına atamadı | Araç seçici ile B'ye geçer | B'de varsayılan görünür; A'ya dönünce A'nın fotoğrafı görünür | Unit |
| AC-VPH-07 | US-VPH-01 | Fotoğraf yüklenemiyor/bozuk veri | Seçim sonrası kayıt başarısız | Kullanıcıya yerelleştirilmiş hata gösterilir; eski fotoğraf korunur | Unit |
| AC-VPH-08 | US-VPH-01 | Erişilebilirlik açık | Fotoğraf butonu/alanı VoiceOver ile odaklanır | "Araç fotoğrafı ekle/değiştir/kaldır" etiketi ve durum okunur | Manual/UIA11y |

### Teknik tasarım (öneri)
- **Depolama:** VIN başına yerel dosya (Application Support/vehicle-photos/<vin>.jpg) veya UserDefaults dışı dosya store; metadata için küçük store. PII/VIN loglanmaz.
- **Seçim:** SwiftUI `PhotosPicker` (iOS 16+) — ek fotoğraf izni istemi gerektirmez.
- **Model/UI:** `VehicleVisualCard` veya yeni `VehiclePhotoCard` bileşeni; `DashboardView` vehicle tab'ına entegre.
- **State:** loading/success/empty/error; büyük görselde downscale/compression.

### Bağımlılıklar
- F-VEH-02 (seçili araç/VIN)
- F-DASH-01 (vehicle tab)

### Riskler
- **R1:** Büyük fotoğraflar bellek/disk kullanımı — downscale+JPEG sıkıştırma gerekli.
- **R2:** VIN dosya adında kullanılırsa path sanitizasyonu gerekli.
- **R3:** Eski cihazlarda PhotosPicker davranışı — iOS 16+ hedefiyle uyumlu doğrulanmalı.

### Definition of Done
- [ ] AC-VPH-01..08 karşılandı.
- [ ] Birim testler eklendi (store, VIN izolasyonu, hata yolu).
- [ ] Xcode build yeşil, mevcut testler kırılmıyor.
- [ ] VoiceOver etiketi/durumu doğrulandı.
- [ ] PII/VIN loglanmıyor.
- [ ] Specs/traceability güncellendi.

---

## 17. Watch UI görsel yenileme (plan)

### Epic
- **EPIC-WUI-01:** Kullanıcı, Apple Watch’ta araç durumunu bir bakışta anlayabilsin; kilit/aç ve kritik bilgiler görsel olarak öne çıksın, mevcut komut/telemetri kuralları korunarak daha kullanıcı dostu bir deneyim sunsun.

### Kapsam / kapsam dışı
- **Kapsam:** `Watch/ToqdasWatchApp.swift` ana ekranı, durum hiyerarşisi, görsel kartlar, metrik düzeni, komut düğmeleri, boş/yükleniyor/eski/veri-yok durumları, erişilebilirlik, TR lokalizasyonu, mevcut WatchLink/WatchSnapshot akışıyla uyum.
- **Kapsam dışı (bu epic):** Araca doğrudan BLE bağlantısı (watchOS kısıtı), yeni backend API, VIN/PII loglama, watch üzerinden yeni kritik komut türleri, fotoğrafın WCSession ile tam çözünürlük aktarımı (açık karar).

### Kullanıcı hikayeleri

| ID | Hikaye | Öncelik |
|---|---|---|
| US-WUI-01 | Watch kullanıcısı olarak araç kilit durumunu ve bağlantı/tazelik durumunu ilk bakışta görebileyim. | Must |
| US-WUI-02 | Watch kullanıcısı olarak Kilitle/Aç aksiyonlarını büyük, net ve güvenli şekilde tetikleyebileyim. | Must |
| US-WUI-03 | Watch kullanıcısı olarak batarya, menzil, sıcaklık, bagaj gibi kritik metrikleri görsel kartlarla hızlı okuyabileyim. | Should |
| US-WUI-04 | Watch kullanıcısı olarak veri eski/bağlantı yok/anahtar hazır değil durumlarında ne yapacağımı anlayabileyim. | Must |
| US-WUI-05 | Watch kullanıcısı olarak görsel düzenin VoiceOver/Dynamic Type ile anlaşılır olmasını bekleyeyim. | Should |
| US-WUI-06 | Watch kullanıcısı olarak iPhone’da seçilen araç görselinin (varsa) saatte sade bir temsili/yer tutucu ile uyumlu görünmesini isteyeyim. | Could |

### Kabul kriterleri (Given/When/Then)

| AC ID | Story | Given | When | Then | Test |
|---|---|---|---|---|---|
| AC-WUI-01 | US-WUI-01 | Taze snapshot (`telemetryAge < 45` gösterim, komut için < 15) ve kilit durumu biliniyor | Kullanıcı watch uygulamasını açar | Üst alanda kilit durumu, ikon, renk tonu ve araç adı net görünür; "eski" yanlış etiketi gösterilmez | UI + Snapshot |
| AC-WUI-02 | US-WUI-01 | Snapshot yok veya telemetri 45 sn+ eski | Ana ekran görüntülenir | "iPhone’dan veri bekleniyor" / "Kilit verisi eski" durumu görsel olarak ayrışır; kullanıcıya yenile/eşitleme yönlendirmesi görünür | UI |
| AC-WUI-03 | US-WUI-02 | `ready=true`, VIN dolu, kilit durumu biliniyor, telemetri komut için taze | Kullanıcı Kilitle/Aç düğmesine dokunur | Onay akışı korunur; düğmeler büyük dokunma alanına sahiptir; işlem iPhone üzerinden iletilir | UI/Manual |
| AC-WUI-04 | US-WUI-02 | `ready=false` veya telemetri komut için bayat | Ana ekran görüntülenir | Kilitle/Aç düğmeleri devre dışı veya engel gerekçesi görünür; yanlış "hazır" iddiası yoktur | UI/Unit |
| AC-WUI-05 | US-WUI-03 | Snapshot’ta batarya/menzil/sıcaklık/bagaj verisi var | Ana ekran görüntülenir | Metrikler görsel kart/ızgara içinde okunur; eksik değerler `—` gösterir, 0 uydurulmaz | UI |
| AC-WUI-06 | US-WUI-04 | `link.reachable=false` veya `recovering=true` | Bağlantı durumu değişir | Durum bandı kullanıcı dostu metinle gösterilir; arka planda olma normal durumu alarm rengiyle abartılmaz | UI |
| AC-WUI-07 | US-WUI-05 | VoiceOver açık | Kullanıcı kilit durumu ve komut düğmelerini gezer | Etiketler durum, tazelik ve engel gerekçesini okur; dekoratif ikonlar gizlenir | Manual/A11y |
| AC-WUI-08 | US-WUI-06 | Araç fotoğrafı özelliği iPhone’da aktif [AC-VPH-*] | Watch UI planı uygulanır | Fotoğraf için watch temsili kararı uygulanır: ya küçük önizleme (boyut limitli) ya görsel yer tutucu; VIN/PII taşınmaz | Design Review |

### Ekran / Navigasyon etkisi

| Ekran | Değişiklik | Navigasyon |
|---|---|---|
| `Watch/ToqdasWatchApp.swift` (WatchGarageView) | Hero durum kartı, metrik grid, aksiyon alanı, durum bandı, ayarlar bölümü görsel hiyerarşiyle yeniden düzenlenir | Root (Watch) |
| `Watch/Widget/ToqdasWatchWidget.swift` | Görsel dil uyumu (renk/ton) gözden geçirilir | Watch complication/widget |
| iPhone `Shared/WatchLink.swift` | Mevcut snapshot akışı korunur; fotoğraf/thumbnail kararı açık karara bağlı | Veri kanalı |

### Durumlar

| Durum | Davranış |
|---|---|
| Loading / no snapshot | "iPhone’dan veri bekleniyor" + nötr görsel |
| Fresh + ready | Kilit durumu öne çıkar, komutlar etkin, metrikler normal |
| Fresh + not ready | Kilit durumu gösterilir; komutlar engelli, gerekçe görünür |
| Stale (>=45 sn) | "Kilit verisi eski"; komut yok; yenile/eşitleme CTA |
| Offline / unreachable | "Son veri X sn/dk önce"; arka plan normal mesajı, alarm değil |
| Recovering | "Yeniden bağlanıyor" durumu, eski veriyle karışmaz |
| Error | Komut sonucu/iletim hatası kısa ve dürüst metinle gösterilir |

### İzinler / Güvenlik / Gizlilik
- Yeni izin beklenmiyor. Mevcut bildirim izni akışı korunur.
- WCSession üzerinden token, sertifika, özel anahtar, VIN görünür metin taşınmaz; mevcut WatchSnapshot kısıtları korunur.
- Loglarda PII/VIN yok.

### Erişilebilirlik / Lokalizasyon
- VoiceOver: kilit durumu, tazelik, bağlantı, komut engel gerekçesi tek anlamlı etiketlerle okunur.
- Dynamic Type / watchOS metin boyutu: kritik metrikler kırpılmaz, `minimumScaleFactor` kontrollü kullanılır.
- Renk tek başına anlam taşımaz; ikon+metin+ton birlikte kullanılır.
- TR varsayılan; yeni metinler lokalizasyon anahtarlarına taşınabilir olmalı [Karar Açık: localization altyapısı kapsamı].

### Teknik bağımlılıklar
- F-WGT-02/F-WGT-03 mevcut snapshot/throttle akışı.
- `WatchSnapshot`, `WatchLink`, `WatchSoundPolicy`, `LockVisual` Core sözleşmeleri.
- F-VEH-05 araç fotoğrafı (yalnız US-WUI-06 için opsiyonel bağımlılık).

### Riskler

| Risk | Etki | Azaltım |
|---|---|---|
| R-WUI-01 Küçük ekranda bilgi yoğunluğu | Okunabilirlik düşer | Glanceable hiyerarşi: hero + 2-4 metrik + 2 ana aksiyon |
| R-WUI-02 WCSession snapshot boyutu | Fotoğraf/thumbnail aktarımı gecikebilir | [Açık Karar] Fotoğrafı watch’a gönderme; varsayılan görsel yer tutucu |
| R-WUI-03 Tazelik/ready semantiği bozulması | Yanlış "hazır/bağlı" iddiası | Mevcut `displayStale`, `telemetryFresh`, `canCommand` kuralları korunur |
| R-WUI-04 WatchOS performans/pil | Sık render/publish maliyeti | Mevcut throttle/timeline politikası korunur |

### Tahmin / Teslim dilimi

| Dilim | İçerik | Tahmin |
|---|---|---|
| S1 | Hero durum kartı + bağlantı/tazelik bandı + durum state’leri | 1 gün |
| S2 | Metrik grid + komut düğmeleri görsel yenileme | 1 gün |
| S3 | A11y, Dynamic Type, VoiceOver, snapshot/UI test güncellemesi | 1 gün |
| S4 (opsiyonel) | Araç görseli/placeholder kararı ve uygulama | 0.5-1 gün |

### Definition of Done
- [ ] AC-WUI-01..07 karşılandı; AC-WUI-08 kararına göre uygulandı veya backlog’a alındı.
- [ ] Mevcut komut güvenlik kuralları değişmedi (`ready`, taze telemetri, onay akışı).
- [ ] Watch build yeşil; mevcut testler kırılmıyor.
- [ ] VoiceOver/Dynamic Type manuel kontrol listesi tamamlandı.
- [ ] PII/VIN logu yok; snapshot sözleşmesi korunuyor.
- [ ] Specs/screen-map/traceability güncellendi.

### Açık kararlar
- **[KARAR-AÇIK-WUI-01]** Araç fotoğrafı watch’a aktarılacak mı? Öneri: ilk dilimde hayır; sadece görsel yer tutucu/ikon. İleride küçük thumbnail (boyut limiti + throttle) değerlendirilebilir.
- **[KARAR-AÇIK-WUI-02]** Watch metinleri `Localizable` altyapısına taşınacak mı, yoksa mevcut TR string yaklaşımı mı korunacak?
- **[KARAR-AÇIK-WUI-03]** Watch UI için snapshot test hedefi (SwiftUI PreviewSnapshot / XCUITest screenshot) eklenecek mi?

---

## 18. Ürün keşfi ve iyileştirme planı

### Epic
- **EPIC-DIS-01:** Mevcut altyapıyla uygulanabilir, kullanıcıya değer sağlayacak yeni özellikler ve iyileştirmeler.

### Kapsam / kapsam dışı
- **Kapsam:** iOS uygulaması, Apple Watch uygulaması, Siri/Shortcuts, Live Activity PoC, tanı özeti.
- **Kapsam dışı:** Android ön plan servisi taşıma, arka planda kapı komutu, CarPlay, çevrimdışı komut kuyruğu, LLM komut yürütme, widget/complication komutu.

### Kullanıcı hikayeleri

| ID | Hikaye | Öncelik |
|---|---|---|
| US-DIS-01 | Kullanıcı olarak saat kurulum ve eşitleme durumunu iPhone'da görebileyim. | Should |
| US-DIS-02 | Kullanıcı olarak son komut sonucunu Siri'den sorabileyim. | Could |
| US-DIS-03 | Kullanıcı olarak şarj veya kilit doğrulama durumunu Live Activity ile görebileyim. | Could |
| US-DIS-04 | Kullanıcı olarak mevcut tanı olaylarını cihazda düz metin olarak okuyabileyim. | Could |

### Kabul kriterleri (Given/When/Then)

| AC ID | Story | Given | When | Then | Test |
|---|---|---|---|---|---|
| AC-DIS-01 | US-DIS-01 | `toqdas.watch.sync.v1` kaydı var | iPhone'da saat durumu ekranı açılır | Kurulu/eşleşmiş/erişilebilir durumu ve son outcome gösterilir | Unit + UI |
| AC-DIS-02 | US-DIS-01 | Kayıt yok | iPhone'da saat durumu ekranı açılır | "Henüz eşitleme yok" gösterilir | UI |
| AC-DIS-03 | US-DIS-02 | `VehicleCommandStatusStore` kaydı var | Kullanıcı Siri ile sorar | Son komut ve doğrulama durumu döndürülür | Unit |
| AC-DIS-04 | US-DIS-02 | Kayıt yok veya 24 saat eski | Kullanıcı Siri ile sorar | "Son komut bulunamadı" döndürülür | Unit |
| AC-DIS-05 | US-DIS-03 | Şarj hedefi aktif | Live Activity başlatılır | Hedefe kalan yüzde gösterilir | Manual/UI |
| AC-DIS-06 | US-DIS-04 | Tanı olayları var | Kullanıcı tanı özetini açar | Okunabilir düz metin listesi gösterilir | Unit + UI |

### İyileştirme özellikleri

| ID | Ad | Platform | Açıklama | Problem | Durum |
|---|---|---|---|---|---|
| IMP-PRX-01 | Yakınlık döngüsü guard kalıcılığı | iOS | Oturum yenilenmesinde `farSeenInCycle` kaybetmesin | Açma guard'ı yeniden bağlantıda sıfırlanıyor | READY |
| IMP-PRX-02 | Geçersiz kalibrasyon gerekçesi görünür | iOS | Anahtar neden kilitli sürekli yazılsın | Kullanıcı neden açamadığını anlamıyor | READY |
| IMP-PRX-03 | ProximityCycleGuard kalıcılığı | iOS | Guard durumunu UserDefaults'a yaz | Döngü kanıtı oturumda kayboluyor | READY |

### Teknik bağımlılıklar
- FD-WCH-01: WatchLink, UserDefaults (`toqdas.watch.sync.v1`).
- FD-SIRI-01: VehicleCommandStatusStore, ReadOnlyIntents.
- FD-LA-01: ActivityKit, WidgetRefreshPolicy.
- FD-DIAG-01: BLEDiagnosticReport, WatchDiagnostics.
- IMP-PRX-01: ProximityCycleGuard, ProximityViewModel.
- IMP-PRX-02: ProximityCalibration, DashboardView+Bluetooth.
- IMP-PRX-03: ProximityCycleGuard, StorageKeys.

### Riskler

| Risk | Etki | Azaltım |
|---|---|---|
| R-DIS-01 Live Activity entitlement | [BAĞIMLILIK] yetki yok | POC ile doğrula |
| R-DIS-02 Focus Filter API | [POC-GEREKLİ] | Apple dokümantasyonu incele |
| R-DIS-03 guard kalıcılığı | Döngü kanıtı yanlış kalabilir | Birim test ile doğrula |

### Tahmin / Teslim dilimi

| Dilim | İçerik | Tahmin |
|---|---|---|
| S1 | FD-WCH-01 + IMP-PRX-02 | 1 gün |
| S2 | FD-SIRI-01 + FD-DIAG-01 | 1 gün |
| S3 | IMP-PRX-01 + IMP-PRX-03 | 1 gün |
| S4 (opsiyonel) | FD-LA-01 POC | 2 gün |

### Definition of Done
- [ ] AC-DIS-01..06 karşılandı.
- [ ] IMP-PRX-01..03 uygulandı ve test edildi.
- [ ] Mevcut testler kırılmıyor.
- [ ] PII/VIN logu yok.
- [ ] Specs/traceability güncellendi.

### Açık kararlar
- **[KARAR-AÇIK-DIS-01]** Live Activity hangi senaryoda kullanılacak? (Şarj hedefi vs kilit doğrulama)
- **[KARAR-AÇIK-DIS-02]** Cihaz içi tanı özeti nerede gösterilecek? (Ayarlar vs CommandView)
- **[KARAR-AÇIK-DIS-03]** Guard kalıcılığı için hangi depolama? (UserDefaults vs dosya)

---

## Özet

- **Toplam feature:** 69 (mevcut 64 + 5 yeni discovery)
- **Must:** 24, **Should:** 30, **Could:** 15
- **Tamamlanan:** 62/69
- **Bekleyen:** F-VEH-05, EPIC-WUI-01, EPIC-DIS-01, Android F0 saha, iOS proximity saha
EOF
echo "written"