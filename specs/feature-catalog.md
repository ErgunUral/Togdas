# Özellik kataloğu

**Tarih:** 25.11.2026  
**Kaynak:** `specs/current-state-analysis.md`, `specs/feature-discovery.md`, `specs/feature-plan.md`

## 1. Mevcut özellik özeti

`specs/feature-plan.md` özeti: 64 feature kaydı, 24 Must, 27 Should, 13 Could. 62 tamamlandı, 2 açık (F-VEH-05, EPIC-WUI-01). Bu katalogda mevcut 64 feature yeniden önerilmez.

## 2. Keşfedilen yeni özellikler

| ID | Ad | Platform | Açıklama | Problem | Değer | Uyumluluk | API/Servis | Bağımlılık | Güvenlik | Performans | Pil | Zorluk | Efor | İş değeri | Teknik | Öncelik | Durum |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| FD-WCH-01 | iPhone'da saat kurulum ve eşitleme durumu | iOS | `toqdas.watch.sync.v1` kaydını okuyup kurulum/eşitleme durumunu göster | Saat veri almıyor, nedeni bilinmiyor | Yüksek | READY | Yok (yerel) | WatchLink, UserDefaults | Düşük | Düşük | Düşük | S | S | 4 | 5 | P1 | READY |
| FD-SIRI-01 | Son komut sonucu salt okunur App Intent | iOS | `VehicleCommandStatusStore` okuyup son komut ve doğrulama durumunu döndür | Kullanıcı son komutun ne olduğunu Siri'den soramıyor | Orta | READY | Yok (yerel) | VehicleCommandStatusStore | Düşük | Düşük | Düşük | S | S | 3 | 5 | P2 | READY |
| FD-LA-01 | Şarj veya kilit doğrulama Live Activity | iOS | Live Activity ile şarj hedefi veya kilit doğrulama durumunu göster | Uygulama kapalıyken şarj/kilit durumu görünmüyor | Orta | EXTENSION | ActivityKit | WidgetRefreshPolicy, WatchSnapshot | Düşük | Orta | Orta | M | M | 3 | 3 | P2 | RESEARCH |
| FD-FOCUS-01 | Sürüş odağında yakınlığı duraklatma | iOS | Driving Focus açıkken yakınlık otomasyonunu duraklat | Sürüş sırasında yanlış tetikleme riski | Orta | RESEARCH | FocusFilterIntent | ProximityViewModel | Düşük | Düşük | Düşük | M | M | 3 | 3 | P3 | RESEARCH |
| FD-DIAG-01 | Cihaz içi tanı özeti | iOS | Mevcut tanı olaylarından düz metin özet üret | Tanı verisi plist çekmeden okunamıyor | Orta | READY | Yok (yerel) | BLEDiagnosticReport, WatchDiagnostics | Düşük | Düşük | Düşük | S | S | 3 | 4 | P2 | READY |

## 3. İyileştirme özellikleri

| ID | Ad | Platform | Açıklama | Problem | Değer | Uyumluluk | API/Servis | Bağımlılık | Güvenlik | Performans | Pil | Zorluk | Efor | İş değeri | Teknik | Öncelik | Durum |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| IMP-PRX-01 | Yakınlık döngüsü guard kalıcılığı | iOS | Oturum yenilenmesinde `farSeenInCycle` kaybetmesin | Açma guard'ı yeniden bağlantıda sıfırlanıyor | Yüksek | EXTENSION | Yok (yerel) | ProximityCycleGuard, ProximityViewModel | Düşük | Düşük | Düşük | S | S | 4 | 4 | P1 | READY |
| IMP-PRX-02 | Geçersiz kalibrasyon gerekçesi görünür | iOS | Anahtar neden kilitli sürekli yazılsın | Kullanıcı neden açamadığını anlamıyor | Orta | READY | Yok (yerel) | ProximityCalibration, UI | Düşük | Düşük | Düşük | XS | XS | 3 | 5 | P1 | READY |
| IMP-PRX-03 | ProximityCycleGuard kalıcılığı | iOS | Guard durumunu UserDefaults'a yaz | Döngü kanıtı oturumda kayboluyor | Orta | READY | Yok (yerel) | ProximityCycleGuard, StorageKeys | Düşük | Düşük | Düşük | S | S | 3 | 4 | P2 | READY |

## 4. Bilinçli ret listesi

| ID | Ret | Neden |
|---|---|---|
| REJ-BG-01 | Arka planda kapı komutu | iOS uyanma garantisi yok. Mevcut monitör komut göndermez. |
| REJ-FGS-01 | Android ProximityService taşıma | Platform desteklemez. |
| REJ-QUEUE-01 | Komut kuyruğu ve retry | İnvariant. |
| REJ-LLM-01 | LLM ile komut | Ses kümesi kapalı. |
| REJ-WIDGET-01 | Widget veya complication komutu | Salt okunur invariant. |
| REJ-CAR-01 | CarPlay | [BAĞIMLILIK] Entitlement ve araç protokolü yok. |
| REJ-OFFLINE-01 | Çevrimdışı komut kuyruğu | İnvariant. |

## 5. Kabul kriterleri özeti

Her özellik için Given/When/Then kriterleri `specs/feature-plan.md` içindeki EPIC ve US kayıtlarına eklenecektir. Yeni özellikler için kabul kriterleri `specs/feature-plan.md` Bölüm 18'de tanımlanmıştır.
