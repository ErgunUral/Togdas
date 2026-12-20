# Toqdas iOS — Mimari Yol Haritası

Bu belge, mevcut çalışan uygulamayı bozmadan **modüler monolit** hedefe taşımak
için sıralamayı ve sınırları tanımlar. Sıfırdan yeniden yazım bu planın parçası
değildir; BLE protokolü, sertifika akışı ve saha doğrulamaları korunacaktır.

## 1. Mevcut durum

Ölçülen başlangıç noktası:

Ölçüm tarihi: 2026-12-20 (`find ... | wc -l`, `swift test` çıktısı).

- `App`: 87 Swift dosyası, yaklaşık 20.720 satır.
- `Core`: 142 Swift dosyası, yaklaşık 18.399 satır.
- `Tests` (SwiftPM, `swift test`, CI'da koşuyor): 1013 birim testi, hepsi geçiyor. `UITests`: 45 test fonksiyonu.
- `ToqdasTests` (Xcode hedefi): 7 dosya; uygulama katmanı birim testiyle korunmuyor.
- `App/DashboardView.swift`: 287 satır (görünüm extension'lara bölünmüş: `+Body`, `+Bluetooth`, `+Commands` vb.).
- `Core/BleConnection.swift`: 1.886 satır, 17 `@Published`. Bölme planı aşağıda; henüz uygulanmadı.
- `App/ToqdasApp.swift`: `GarageModel` ve `GarageView` aynı dosyada, `GarageModel` 39 fonksiyon.

Güçlü yanlar:

- `Core` büyük ölçüde App katmanından ayrılmış.
- BLE protokolü, komut kapıları, yakınlık, şarj ve ses politikaları test edilebilir.
- Gerçek API ile çalışan E2E harness mevcut.
- Hata ve tanı bilgisi kullanıcıya gösteriliyor.

Darboğazlar:

- `DashboardView` hem görünüm hem feature state hem de yan etki taşıyor.
- `BleConnection` taşıma, el sıkışma, komut kuyruğu, tanı ve hata yönetimini birlikte yürütüyor.
- `GarageModel` oturum, araç listesi, BLE, Watch, Widget ve geofence'i birlikte yönetiyor.
- Hata nedenleri çoğunlukla `lastEvent: String`; güvenlik kararları için tipli model yok.
- UI doğrudan servis ve `UserDefaults` erişimi yapıyor.
- `Core` içinde `CoreBluetooth` ve `CoreLocation` var; domain tamamen saf değil.

## 2. Hedef modül haritası

```text
ToqdasApp/                 # kompozisyon kökü, DI, uygulama yaşam döngüsü
Features/
  Garage/
  Dashboard/
  DigitalKey/
  Commands/
  Charging/
  Trips/
  Voice/
  Account/
Domain/
  Models/
  Policies/
  Errors/
Services/
  API/
  BLE/
  Keychain/
  Watch/
  Widget/
  Notifications/
  Location/
  Speech/
DesignSystem/
```

Bağımlılık kuralları:

- `Features -> Domain + Service protokolleri`
- `Services -> Domain`
- `App -> hepsi`
- `Domain -> yalnız Foundation`
- Özellik modülleri birbirini import etmez.
- UI; `ToggAPI`, `BleConnection`, `UserDefaults` gibi somut servisleri doğrudan kullanmaz.

## 3. BLE sınırı

BLE, tek bir sınıftan şu parçalara ayrılacak:

- `BLETransport`: yalnız CoreBluetooth tarama, bağlanma, yazma ve ham olay.
- `BLESession`: sertifika, araç anahtarı, challenge, READY durum makinesi.
- `BLECommandService`: komut kuyruğu, zaman aşımı, onay ve telemetri doğrulaması.
- `BLEDiagnostics`: tanı olayları, RSSI, hata sınıflandırması ve rapor.
- `BLEClient`: SwiftUI için `@MainActor ObservableObject` kabuk.

Durumlar:

```swift
enum BLESessionState {
    case idle
    case scanning
    case connecting
    case certificate
    case awaitingVehicleKey
    case ready
    case failed(BLEIssue)
}
```

Hata nedenleri string yerine tipli olacak:

```swift
enum BLEIssue {
    case ownerKeyConflict
    case vehicleKeyMissing
    case staleTelemetry
    case commandInFlight
    case disconnected
    case transportTimeout
}
```

Komut sonucu `Bool` yerine aşamalı olacak:

```swift
enum CommandReceipt {
    case queued
    case sent
    case acknowledged
    case verified
    case failed(BLEIssue)
}
```

Bu değişiklikler, "kapı açılmadı" durumunda komutun hangi aşamada ve neden
durduğunu kullanıcıya göstermeyi zorunlu hale getirir.

### Açılışta ön bağlantı, pasif düğmeler, "hazır olunca bildir"

- Uygulama açılışında `BleLinkCoordinator.startIfDesired` bağlantıyı
  kendiliğinden kurar (komut göndermez). Kopma sonrası denemeler yine
  "bağlı tut / yakınlık" iznine bağlıdır; ön bağlantı tek seferliktir.
- Hero düğmesi aşamayı yazar (aranıyor / bağlanıyor / anahtar doğrulanıyor)
  ve o sırada pasiftir. Bluetooth kapalı ya da eşleşme yenileme gerekiyorsa
  düğme etkin kalır, neden alt satırda yazar.
- Hızlı kontrol döşemeleri ve cam düğmeleri yalnız READY + taze (15 sn)
  imzalı telemetride etkindir; aksi hâlde pasif ve tek satır nedeni görünür.
  Gerçek kapı yine `BLECommandPolicy`'dir: UI pasifliği kapının yerine geçmez.
- "Hazır olunca bildir" yalnız kullanıcı isterse tek yerel bildirim gönderir;
  5 dakika içinde sonuçlanmazsa sessizce düşer. Uygulama askıya alınmışsa
  bildirim gelmez — bu sınır metinde açıkça yazar.
- Saatte kilitle/aç/bagaj düğmeleri zaten vardı: istek `WCSession` ile
  iletilir, telefon erişilebilir değilse tek kez kuyruğa bırakılır (retry yok),
  kimlik doğrulama + taze telemetri yoksa istek reddedilir.

## 4. Feature state sınırı

`DashboardView` yalnız sekme yönlendirmesi ve ortak kabuk olacak. Her sekme
kendi görünümüne ve store'una ayrılacak:

- `OverviewView` + `OverviewStore`
- `ClimateView` + `ClimateStore`
- `ChargingView` + `ChargingStore`
- `HealthView` + `HealthStore`
- `BLEStatusView` + `BLEStatusStore`
- `QuickActionsView`

Store sözleşmesi:

```swift
@MainActor
final class DashboardStore: ObservableObject {
    struct State { /* yükleniyor, veri, hata, seçili araç */ }
    enum Action { case refresh, selectTab, lock, unlock, ... }
    func send(_ action: Action) async
}
```

Görünümler state okur, action gönderir. API/BLE yan etkileri store'da kalır.

## 5. Kompozisyon kökü ve DI

`GarageModel` şu parçalara ayrılacak:

- `SessionStore`: oturum, giriş/çıkış.
- `GarageStore`: araç listesi ve seçim.
- `WatchBridge`: WatchConnectivity.
- `WidgetBridge`: snapshot ve yenileme.
- `GeofenceCoordinator`: bölge giriş/çıkışı.
- `BLEConnectionCoordinator`: bağlantı yaşam döngüsü.

Bağımlılıklar `AppDependencies` üzerinden enjekte edilecek:

```swift
struct AppDependencies {
    let api: any ToggAPIProtocol
    let ble: any BLEClientProtocol
    let clock: any ClockProtocol
    let preferences: GaragePreferences
    let notifications: any NotificationService
}
```

Testlerde `FakeAPI`, `FakeBLE`, `FakeClock` kullanılacak. Tekil (singleton)
servis ve doğrudan `UserDefaults` erişimi azaltılacak.

## 6. Uygulama sırası

Her faz sonunda uygulama çalışır ve mevcut testler yeşil kalır.

1. **Ölç ve dondur**
   - Bu belge ve ADR'ler.
   - Başlangıç metrikleri: build süresi, crash/CPU, READY süresi, kopma sayısı,
     komut başarı oranı.

2. **BLE'yi ayır**
   - Davranış değişmeden transport, session, command ve diagnostics ayrımı.
   - Scripted BLE olaylarıyla state machine testleri.
   - En yüksek fayda burada.

3. **Kompozisyon kökü + DI**
   - `AppDependencies` ve protokoller.
   - `GarageModel`'i parçala.
   - Testlerde fake servisler.

4. **Dashboard'u böl**
   - Sekmeler ve kartlar ayrı dosyalara.
   - `DashboardStore` ile tek yönlü akış.
   - Dosya başına hedef: mümkünse 500 satır altı.

5. **Modülerleştir**
   - Önce `ToqdasDomain`, `ToqdasServices`, `ToqdasUI` local SPM paketleri.
   - Sonra özellik modülleri.
   - `generate_project.rb` kullanılıyorsa paket yapısı oraya işlenmeli.

6. **Kalite kapıları**
   - CI: build + test + SwiftFormat + strict concurrency uyarıları.
   - UI testleri: komut neden kapalı, sahip anahtarı çakışması, eşleştirme bekliyor.
   - Fiziksel BLE testleri ayrı manuel smoke checklist.

## 7. Başarı ölçütleri

- Kapı komutu: gönderilen / onaylanan / telemetriyle doğrulanan oranı.
- READY'ye ulaşma süresi.
- Oturum başına kopma ve yeniden bağlanma sayısı.
- `vehicleKeyMissing` ve `ownerKeyConflict` sayıları.
- Crash-free session ve CPU watchdog olayları.
- En büyük dosya boyutu, build süresi ve test kapsamı.

## 8. İlerleme

- **Arayüz F8 — Enerji (2026-11-18, 649 + 44):** Sekme durum şeridiyle
  başlıyor: şarj hâli (canlı oturum / "Şarj durumu bilinmiyor"), batarya,
  hedef ve hedefe kalan. İlk ekranda dört blok; geçmiş, hesaplama ve
  istasyonlar **"Geçmiş ve araçlar"** aç/kapasının altında. Ölü `chargingTab`
  kopyası silindi. Şarj pill'i `DSStatus.charging/.idle` ile dürüst.
- **Arayüz F9 — Bakım (2026-11-18):** Durum şeridi 12 V, lastik (en düşük
  PSI) ve iç sıcaklığı gösterir. Fren/motor uyarısı, 12 V < %40 veya kritik
  lastik varsa başlık uyarıyı söyler. **Lastik verisi yokken "Araç sağlıklı"
  denmez**, "Lastik verisi yok" yazar. BLE tanısı "Tanı ve bağlantı"
  derinliğinde. Kart zemini uygulama genelinde `dsCard()` tokenına geçti.
- **Arayüz F10 — Hesap ve menü (2026-11-18):** Hesap Merkezi kart dili,
  iskelet yükleme, boş durum ve hata durumunda "Yeniden dene". Üst menü 9
  öğeye indi; **Bluetooth** (komutlar/tarama) ve **Görünüm** (tema, yoğunluk,
  tasarım önizleme) alt menü oldu.
- **Arayüz F11 — "Tüm kontroller" ayrı ekran denemesi (2026-11-18):**
  Sheet olarak sunulduğunda yuvalanmış sunumlar (dijital anahtar kurulumu,
  yakınlık kalibrasyonu, senaryo rehberi) açılmıyordu: sunum sahipliği
  `DashboardView`da, içerik ise sheet'te kalıyordu. **Geri alındı**; derinlik
  satır içi aç/kapa olarak korundu. Ayrı ekran için kartların ve alt
  sheet'lerin kendi görünümüne taşınması gerekir.
- **Arayüz F12 — Widget ve saat (2026-11-18):** Widget zemini `0x0A0F14`,
  vurgu `0x00D2C8`, negatif ton `0xFF3D00`; saat uygulaması aynı vurguyu
  kullanıyor (`ToqdasWatch` şeması `generic/platform=watchOS` ile derlendi).
- **Arayüz F13 — Cila (2026-11-18):** XXXL testi Enerji/Bakım şeritlerini de
  kapsıyor; boş durum eylemleri ve aç/kapa satırları en az 44 pt; erişilebilirlik
  denetimi dört sekmede de temiz.
- **Kilitleme artık tek komut (2026-11-18):** Cihaz kayıtları, kilidin cam
  kapatma adımına zincirlenmesinin kilidi engellediğini gösterdi
  (17.11 22:08 · kod 7 `linkLost`; kilit hiç gönderilmedi; 21:55'te aynı akış
  cam onayı alınca kilit doğrulandı). Artık **"Kilitle" yalnız kod 1**
  gönderir. Kilit onayı alındıktan sonra cam kapatma **otomatik ve
  best-effort** denenir (18.11 kararı: "kilitle = komple kapanma" beklentisi):
  otomatik komut makbuz üretmez, bu yüzden "Son komut" kilitten kopmaz ve cam
  adımının kopması kilit kaydını kirletmez; kilit doğrulaması da kesilmez.
  Yakınlık otomasyonu aynı akışı kullanır. Cam konumu imzalı telemetride
  **yok**; uygulama yalnız aracın komut onayını görür, camın fiziksel olarak
  kapandığını doğrulayamaz.
  **Araç başı doğrulama (18.11 18:13):** "Kilidi aç" ve "Kilitle" fiziksel
  olarak başarılı; makbuzlar imzalı telemetriyle **doğrulandı**. Kilit
  onayından 1 sn sonra otomatik "Camları kapat" gönderildi ve araç aldı
  (18:13:58); camların fiziksel hareketi kullanıcı gözlemi bekliyor.
  18:10:41'de aynı otomatik adım gönderildi, 3 sn sonra bağlantı koptu:
  kilit kaydı kirlenmedi, tanıya `command_interrupted` düştü.
  **Cam komutu fiziksel etki üretmiyor (18.11, açık):** 18:50'de 10+ manuel
  "Yan camları kapat" ve iki otomatik kapatma araç tarafından ACK'lendi, camlar
  hareket etmedi. Resmî APK (1.0.24.57.18-TEST) tersine mühendislikle
  doğrulandı: **kod 6 = windowsOpen, kod 7 = windowsClose**, gövde bizimkiyle
  aynı (kod + araç saati) ve resmî uygulama da cam konumunu doğrulayamıyor
  (`physicalStateVerified: false`). Ancak resmî uygulama **manuel cam
  komutlarını yalnız "kayıtlı test telefonu"nda** açıyor
  ("Bu özellik yalnız kayıtlı test telefonunda açık"); otomatik kapatma
  (kilit sonrası) bu kapıdan muaf. "Cam saha profili" yalnız doğrulanmış T10X +
  yazılım sürümünde seçilebiliyor. Sonuç: kodlar doğru, araç ACK veriyor ama
  uygulamıyor; destek araç yazılımına/yetkilendirmeye bağlı görünüyor.
  **Saha bulgusu (18.11, akşam):** Tek "Yan camları kapat" camı yalnız kısa bir
  adım oynatıyor; komut tekrarlandıkça cam tamamen kapanıyor. Yani araç kodu
  "basılı tut" gibi işliyor. Çözüm: tek dokunuşta sınırlı **darbe dizisi**
  (8 komut, 1,2 sn arayla) gönderilir; kullanıcı yeni komut verirse dizi iptal
  edilir. Darbeler makbuz üretmez; "Son komut" ilk kullanıcı komutunda kalır.
  Cam konumu hâlâ doğrulanamaz.
- **Cam açma ikincil (2026-11-18):** Protokolde cam açma var (kod 6,
  17.11 21:09:11'de bir kez ACK). Park hâlinde açık cam bırakmak yağmur ve
  hırsızlık riski taşıdığı için **"Yan camları kapat" birincil** (dolu accent,
  onay ister), **"Yan camları aç" ikincil** (düz satır, "Onay ister"); açma
  onay metni riski söyler. Cam konumu doğrulanamadığı notu ikisinin altında
  tek yerde durur.
- **Kopmada "iletilmedi" iddiası kaldırıldı (2026-11-18):** Saat günlüğü +
  telefon kaydı: 18.11 16:54:04'te "Kilitle" gönderildi, 16:54:06'da bağlantı
  koptu (kayıt: "komut araca iletilmedi"), 16:56:14'te imzalı telemetri
  **kilitli** dedi. Yani kopma ack'i yutmuş olabilir; komut ulaşmış olabilir.
  Artık kopmada metin "komutun araca ulaştığı doğrulanamadı" der ve
  `LockVerificationPolicy.window` (90 sn) içinde gelen imzalı telemetri hedefi
  gösterirse aynı kayıt **"doğrulandı · gecikmeli"** olur (not: bağlantı komut
  sırasında koptu). Yeni komut bu niyeti iptal eder; retry yok.
- **Arayüz F7 — durum yokken "Hızlı kontroller" (2026-11-18, 649 + 43):**
  Dört karo da "Bilinmiyor" iken bölüm ölü görünüyordu. Artık kilit/bagaj/
  sürüş/iklim değerlerinden **hiçbiri** yoksa dört karo yerine tek eylem
  kartı çıkar: "Araç durumu henüz okunmadı" + **Araçla bağlan** (BLE hazırsa
  "Durumu oku" → sertifika/oturum). En az bir değer varsa karolar gösterilir
  ve yalnız bilinmeyenler "Bilinmiyor" der. `EmptyState` birincil (dolu)
  eylem düğmesi kazandı (`prominentAction`).
  Karo son hâli — canlı → son bilinen (yaşlı) → (hiçbiri yoksa kart):
  **Kapılar** "Kilitli"/"Kilit açık" · **İklimlendirme** "Açık · 22,0 °C" /
  "Kapalı" (komut sonucu; özetlenmez) · **Arka Bagaj** "Açık"/"Kapalı" ·
  **Sürüş** "Hazır" (yalnız `powerState == 4`) / "Hazır değil".
- **Arayüz F6 — "son bilinen" araç durumu (2026-11-18, 649 birim + 43 UI):**
  Hızlı kontrol karoları canlı BLE verisi yokken hep "Bilinmiyor" kalıyordu;
  gerçek kullanımda BLE oturumları 3–60 sn olduğu için ekran fiilen boş
  görünüyordu. `Core/VehicleStateSnapshot` + `VehicleStateSnapshotStore`:
  son **imzalı** telemetrinin kilit/bagaj/sürüş değerleri VIN başına diske
  yazılır, yaş etiketiyle gösterilir ("Kilitli · 2 saat önce", "Hazır değil ·
  2 saat önce"). 90 sn altı yaş yazılmaz; **24 saatten eski kayıt yüklenmez
  ve diskten silinir**; kayıt yoksa "Bilinmiyor" (değer uydurulmaz).
  Durum şeridi de aynı önceliği kullanır (canlı → son bilinen → bilinmiyor)
  ve alt not "Gösterilen değer N saat önce alınan imzalı telemetriden" der.
  İklimlendirme karo durumu bilinçli olarak "Bilinmiyor": klima bir ölçüm
  değil, komut sonucu; ack uygulandı anlamına gelmediği için eski değer
  "son bilinen" diye sunulmaz. DEBUG: `-seedStateSnapshot` (2 saatlik kayıt).
- **Arayüz F5 — cila ve UI test turu (2026-11-18, 643 birim + 43 UI test):**
  "Hızlı kontroller" karoları ters kurulmuştu (büyük yazı değer, küçük yazı
  ad; veri yoksa büyük yazı "—" kalıyordu) → **ad büyük, durum küçük**
  ("Kapılar · Kilit bilinmiyor", "Sürüş · Hazır değil"). Bilinmeyen değer
  "Bilinmiyor" der; uydurma yok. Eski `VehicleVisualCard` (kalan menzil)
  kaldırıldı: yeni `StatusHero` ile aynı veriyi tekrarlıyor ve **her sekmede**
  görünüyordu. Palet göçü tamamlandı: `themeName` varsayılanı `corporate`;
  kayıtlı eski değer (togg/ocean/graphite) açılışta kurumsala yazılır
  (VoiceOver "seçili" bildirir, seçici boş görünmez). Hesap Merkezi'ndeki
  dekoratif ikonlar `accessibilityHidden` (denetim "bell.badge.fill"
  okumasını yakaladı). UI testleri yeni bilgi mimarisine göre düzeltildi:
  `Tüm kontroller` derinliği (`vehicle.allControls`), menzil "365 km",
  bütçe → Enerji, bakım → Bakım, hesap → sekme; "düzen" testleri
  **yoğunluk** (Rahat/Sıkı) kalıcılığına dönüştü. Hata ayıklama argümanları:
  `-openTab=<vehicle|energy|care|account>`, `-scrollQuickActions`,
  `-scrollCamControls`.
  **Sonuç: 43/43 UI testi yeşil** (iPhone 17 Pro Max simülatörü, iOS 18.6).
- **Arayüz yenilemesi F1–F4 — kabuk, Araç sekmesi, dinamik öncelik
  (2026-11-18, 643 test):** Gezinme tek amaçlı dörde indirildi:
  **Araç · Enerji · Bakım · Hesap** (`DashboardTab` üyeleri
  `vehicle/energy/care/account`; iklimlendirme ayrı sekme değil,
  "Araç → Tüm kontroller" derinliğinde ve hızlı karolarda). Alt bar:
  seçili sekme için yumuşak vurgu kapsülü + 44pt hedef (erişilebilirlik
  kimlikleri `tab.<raw>` korunur). "Hesap" artık gerçek sekme
  (`AccountCenterView` kendi `NavigationStack`'inde); menüdeki
  "Bildirimler & destek" sekmeye yönlendirir.
  **Araç ekranı** (`vehicleTab`): güvenlik şeridi → `StatusHero` (kilit,
  son görülme, batarya/menzil/12 V, durum rozeti) → **"Şimdi önemli"**
  (en fazla 3 kart) → `ActionTile` 2 sütun (Kapılar/İklim/Bagaj/Sürüş) →
  son komut kartı → **"Tüm kontroller"** (aşamalı açıklama: klima, uzaklaşma
  bileti, cam/kontrol, yakınlık, geofence, son görülme, Bluetooth).
  Dinamik sıralama `Core/DashboardPriorityEngine` (saf, 13 test): bağlantı
  yok, 12 V kritik/uyarı, komut doğrulanamadı, kapı/bagaj açık, veri eski,
  sinyal zayıf, şarj hedefi, hazır (yalnız `powerState == 4`). Metinler
  ölçüleni söyler; eksik değer için yüzde/süre uydurulmaz, "araç reddetti"
  yazılmaz. Öncelik yoksa dürüst boş durum: "Şimdi acil bir şey yok".
  Eski 4 "düzen" seçimi 2 gerçek tercihe indi: **Yoğunluk (Rahat/Sıkı)**;
  kayıtlı `classic/sport/technical` → Rahat, `minimal` → Sıkı (sessiz
  sıfırlama yok). Enerji sekmesi: canlı oturum + hedef + bütçe + geçmiş +
  hesap + istasyonlar. Bakım: sağlık + servis + sürüş istatistikleri +
  teknik özet. **İlk açılış tanıtımı** (`App/FirstRunSheet.swift`, 3 adım,
  atlanabilir, `toqdas.onboarding.seen.v1`; UI testlerinde atlanır) ve
  Reduce Motion uyumlu kart girişi (`dsAppear`) eklendi. UI testleri yeni
  sekme adlarına ve iklimlendirmenin derinliğine güncellendi.
- **Arayüz yenilemesi F0 — kurumsal tasarım sistemi (2026-11-18):**
  `App/DesignSystem.swift` (spacing 4/8/12/16/24/32, radius 12/16/20,
  elevation, `StatusPill`/`DSStatus` tek durum dili, `StatusHero`,
  `PriorityCard`, `ActionTile` 2 sütun ≥56pt, `MetricCell`, `DataRow`,
  `SectionHeader`, `EmptyState`, `SkeletonRow`, `ToastBanner`, `SheetShell`,
  Reduce Motion uyumlu `dsAppear`) + `App/DesignPreviewView.swift`
  (menü → "Tasarım önizleme"; veri okumaz, komut göndermez). Palet göçü:
  3 dağınık palet (Togg Gece/Okyanus/Grafit) → **Kurumsal** ve
  **Yüksek Kontrast**; eski `StorageKeys.theme` değerleri kurumsala
  eşlenir (kayıt silinmez). Seçici yalnız iki paleti gösterir.
- **Saat ses/bildirim katmanı (2026-11-18, 630 test):** Ses kararları
  `ToqdasWatchApp` içine dağılmıştı (3 olay, 3 magic `UserDefaults`
  anahtarı, tek ton) ve **kilit duyurusu tazelik kontrolü yapmıyordu** —
  gövde metni eski snapshot'tan bile "imzalı telemetriyle doğrulandı"
  diyordu. Eklendi: `Core/WatchSoundPolicy` (olay → kanal/ton/sönümleme/
  metin, saf ve testli; 6 olay: connected, resumed, locked, unlocked,
  commandForwarded, commandFailed) + `WatchSoundSettings` (üç anahtar:
  bağlantı/kilit/komut, varsayılan açık, VIN yok). Ön planda watchOS kendi
  bildirimini sessiz işlediği için **kilit ve açılma tonları** eklendi
  (alçalan/yükselen çift nota; bağlantı 880→1175 Hz); arka planda ayrım
  hâlâ bildirim sayısıyla (kilit 1, açık 2). Tazelik şartı yalnız araç
  durumu iddiası taşıyan olaylarda (`requiresFreshData`), komut sonucunda
  değil. "forwarded" metni "Komut iletildi" der — ack uygulandı anlamına
  gelmez. `AVAudioSession` artık çalma bitince kapatılıyor
  (`mixWithOthers`, `notifyOthersOnDeactivation`) — eskiden
  `setActive(false)` hiç çağrılmıyordu. Saatte **"Ses ve bildirimler"**
  bölümü (watchOS'ta `DisclosureGroup` yok → aç/kapa düğmesi): üç anahtar,
  bildirim izni durumu ("Arka planda ses kapalı · Ayarlar > Bildirimler")
  ve "Sesi dene". Tanı: `ses · <olay> · <kanal|susturma nedeni>` saat
  günlüğüne yazılır. Yeni Core dosyası saat hedefine eklendi (Sources fazı
  `995D61EAA56DA73CB212EB4A`).
- **UI/UX planı Faz U1–U3 (2026-11-12, 437 test):**
  - U1 tip ölçeği: `ToggText` (7 semantik stil, `ToggTheme.text`) — 158
    sabit `.system(size:)` taşıma; monospace meta sabit kalır; ClimateCard
    hero sayısı `@ScaledMetric`; Dynamic Type xxxLarge ile sınır (`eca1d69`).
  - U2 durum renk sözlüğü: `Core/VisualTone` (positive/warning/negative/
    neutral) + `LockVisual.tone` + `BleConnection.State.visualTone`
    (BleConnection.swift'te — Widget/Watch hedefleri BleConnection'sız
    derler); `ToggTheme.color(for:)`; Widget lockTint/canlılık ve saat
    lockColor aynı tonlardan (`c1bd83a`).
  - U3 erişilebilirlik: kapı kutucukları VoiceOver, ≥44pt vurma hedefleri
    (sekmeler, BLE düğmeleri, klima toggle/cam komutları), Reduce Motion
    desteği (`8ad220b`).
- **Watch planı Faz W1–W3 (2026-11-12):**
  - W1 cihaz kurulumu: Watch Ultra 2 Mac'e eşleşti, Geliştirici Modu; watch
    build `buildWatch/` ile kurulu (UDID takıma kayıtlı).
  - W2 saat UI denetimi (`2b6558e`): kilit ikonu `.largeTitle.weight(.semibold)`,
    complication `lockColor` `LockVisual`'dan (eski veri → turuncu, bilgi yok
    → gri); köşe gauge 8pt kasıtlı sabit.
  - W3 app group provizyonu (`1c151ee` + `e594746`): `group.com.toqdas.ios`
    4 entitlements dosyasına yazıldı; Xcode 27.2 GUI'de 4 hedefe
    DEVELOPMENT_TEAM=2QAL5894CY seçildi → otomatik imzalama portal kaydını
    yaptı, 4 profil app group'lu doğrulandı. App group'lu build'ler kuruldu
    (17, 14, Watch Ultra 2). Kısıt: Personal Team profilleri ~7 gün ömürlü.
  - W4 araç başı doğrulaması: `Docs/W4-Yakinlik-Dogrulama.md` (bekliyor).
- **Senaryolar Rehberi (2026-11-13, 447 test, `8a7aec6`):**
  - `Core/ScenarioContent` (saf, testli): 7 bölüm — Bağlantı & Anahtar,
    Yakınlık Otomasyonu, Komutlar, Saat & Widget, Enerji & Şarj,
    Bildirimler, Sık Karşılaşılan Durumlar; her senaryo
    tetik→ne olur→şart→aksarsa kalıbında; `ScenarioLiveStatus`
    rozetleri (BLE/otomasyon/kalibrasyon/telemetri, bilgi yok → nötr).
  - `App/ScenarioGuideSheet` (U1/U2/U3 uyumlu) + girişler: header
    menüsü ve yakınlık kartı `book` düğmesi (odaklı açılış); `?`
    kalibrasyon sheet'i değişmedi.
    - Kurulum bölümü eklendi (2026-11-13, 450 test, `9e6468b`): 8. bölüm
    ilk sırada — Togg ID girişi, izinler (Bluetooth/bildirim/mikrofon/
    konum), Bluetooth 5 adımlı rehber (`BLESetupGuideSheet` özeti, gerçek
    düğme adı "Kurulumu adım adım dinle"), widget/saat ekleme, geofence
    (resmî metin: "Bölgeye girince açma, çıkınca kilitleme denenir";
    'Her zaman' izni şart).
- **Yakınlık otomatik komut bildirimi (2026-11-13, 459 test, `a53d1be`):**
  - `Core/ProximityCommandNotice` (saf, testli): `BleConnection.lastEvent`
    metnini verified/failed olarak yorumlar (doğrulama: "araç durumuyla
    doğrulandı" / "hedef değerle eşleşiyor"; başarısızlık: "kilit
    değişikliği doğrulanamadı"). Başarısız otomatik komut için bildirim
    taslağı — "doğrulanamadı" ve "başlatılamadı" ayrımı; metin "komut
    yeniden gönderilmedi" der (davranışa sadık). Kimlik VIN içerir,
    başlık/gövde VIN'siz.
  - Dashboard: yalnız yakınlık kaynaklı komutlar için 60 sn penceresiyle
    bildirim; manuel komutlar hariç. Not: açma tarafını BLE katmanı zaten
    `pendingLockVerification` ile doğruluyordu — eksik olan sonucun
    bildirime dönüşmesiydi.
  - Repo hijyeni: `build17/`, `buildWatch/` git takibinden çıkarıldı
    (`.gitignore`, `cd1deba`; önceki commit'lerde birikmişti).
- **Eşleşme kurtarma rehberi (2026-11-13, 464 test, `83d62bd`):**
  - `Core/PairingRecovery` (saf, testli): `pairingLost` için başlık +
    3 adım + özet tek kaynak; banner ve bildirim aynı metni kullanır
    ("Bu tamamlanana kadar otomatik komut gönderilmez"). iOS bağı OS
    seviyesinde olduğundan kurtarma cihaz ayarlarından unutup yeniden
    eşleştirmedir; uygulama kendi silemez.
  - Dashboard `needsRepair` banner'ı Core metinlerine bağlandı; kurtarma
    bildirimi araç başına günde bir (`StorageKeys.pairingRecoveryNotified`).
- **Geofence ↔ yakınlık çakışma koruması (2026-11-13, 471 test, `22dbfc4`):**
  - `Core/AutomaticCommandLedger` (saf, testli): kaynak + eylem başına son
    otomatik komut zamanı. Geofence giriş/çıkışı artık yakınlık guard'larını
    atlamıyor; iki kaynak 30 sn içinde aynı eylemi tekrarlamıyor
    (`geofence_*_skipped`, `proximity_*_skipped` tanı satırları).
- **Kalibrasyon eskimesi (2026-11-13, 477 test, `9543964`):**
  - `Core/ProximityCalibrationAge` (saf, testli): 30 gün eşiği; hiç kalibre
    edilmemiş durum uyarı üretmez. `ProximitySettings` ölçüm anını VIN
    bazlı saklar (`toqdas.proximity.calibrationAt.<vin>`, sıfırlamada
    temizlenir). Yakınlık kartında turuncu bilgilendirme notu; otomasyonu
    kapatmaz, komut göndermez.
- **Saat tanısı (2026-11-13, 483 test, `26486ea`):**
  - `Core/WatchDiagnostics` (saf, testli): saat UserDefaults'unda halka
    tampon (40 olay, `toqdas.watch.diagnostics.v1`). `WatchLink` kayıt
    noktaları: snapshot alındı, yenileme isteği/reddi, komut sonucu
    (`status`), oturum ve erişilebilirlik değişimi. VIN/token yazılmaz;
    UI etkisi yok, komut/ağ kullanımı yok (saha tanısı plist'ten okunur).
- **Eşleşme onarım kilidi + zayıf sinyal seyreltmesi (2026-11-13, 486 test, `02fc072`):**
  - `BleReconnectPolicy.shouldStartConnection`: `needsRepair` varken yalnız
    kullanıcı onayı (`clearRepair: true`) bağlantı başlatır. `BleConnection.start`
    artık onarım durumunu kendiliğinden **sıfırlamaz**; sonsuz
    `pairing_lost` döngüsü biter. Yeni `BleLinkCoordinator.retryAfterRepair()`
    ve Dashboard kurtarma kartındaki “yeniden dene” düğmesi tek açma yolu.
  - `BleReconnectPolicy.weakDropLimit = 3`: üst üste 3 zayıf sinyal
    kopmasından sonra yeniden bağlanma 60 sn’ye seyreltilir (`weak_drop`
    tanısı); 60 sn kararlı bağlantıda veya uygulama öne gelince sıfırlanır.
    Log kanıtı: RSSI −89…−98, oturum 59/44 sn, 8/8 doğrulama başarılı.
- **Tutarlı bağlantı yapısı (2026-11-13, 511 test, `c987c60`):**
  - Tek yaşam döngüsü sahibi: pano içindeki yeniden bağlanma/sayaç durumu
    kaldırıldı; `BleLinkCoordinator` tek kaynak.
  - `Core/BlePhase` + `BlePhaseMachine`: tek faz modeli (idle, searching,
    connecting, authenticating, ready, degraded, repairRequired,
    pairingWait, radioOff, stopped); öncelik sırası sabit ve testli.
  - `Core/KeyIdentity`: dijital imza anahtarının kısa parmak izi (SHA-256/4
    bayt). Anahtar değişimi sessizce kabul edilmez → onarım akışı.
    Sertifika rotasyonu yalnız tanı (`certificate_rotated`).
  - `Core/PairingRepairState` + `PairingRepairStore`: onarım durumu oturumlar
    arası kalıcı (`toqdas.pairing.repair.<vin>`); `Core/ReconnectBudget`:
    deneme/zayıf/eşleştirme sayaçları tek değer tipi.
  - `Core/BlePhaseLog`: son 20 faz geçişi (`toqdas.ble.phase.v1`).
- **Kilit doğrulamasının saate görünürlüğü (2026-11-17, 579
  test):** Belirti: "aracın kilitlendiğini görmüyorum" — kanıtta
  komutlar başarıyla gidiyordu ama sonucu saat yansımamıyordu. Üç
  kopukluk kapatıldı: (1) saatten gönderilen kilit/aç komutu artık
  widget/saat "son komut" kaydına da yazılıyor (önceden yalnız
  panodan gönderim yazıyordu); (2) imzalı telemetri doğrulaması
  (`lastCommandReceipt` .verified) saat snapshot'ına anında gidiyor;
  (3) doğrulanamayan komut (.failed — bağlantı komuttan sonra koptu
  dahil) "doğrulanamadı" etiketiyle kayda yazılıyor; sessiz kaybolma
  yok. Yön eşleşmesi: "Kilidi aç" → "Kilit açma", "Kilitle"/cam
  akışı → "Kilitleme".
- **Saat kilit geçişi sesleri (2026-11-17, 579 test):** Anahtarlık
  davranışı: kilit AÇILDIĞINDA çift bildirim (0,5 sn arayla, çift bip
  hissi), KİLİTLENDİĞİNDE tek bildirim (tek bip). watchOS özel
  bildirim sesini desteklemez (`soundNamed` API_UNAVAILABLE — SDK
  başlığıyla doğrulandı) → ayrım bildirim sayısıyla üretilir, default
  ses. Saatte `previousLocked` geçiş izleme + yön başına 15 sn
  sönümleme (`toqdas.watch.lockAnnouncedAt` /
  `toqdas.watch.unlockAnnouncedAt`); ön planda haptik (.success /
  .notification). `NotificationPoster.post`'a `delay` parametresi
  eklendi (zamanlanmış tetikleyici); `Draft.soundName` iOS tarafında
  saklı (watchOS guard'lı). Metinler: "Araç kilitlendi" / "Araç
  kilidi açıldı" (telemetri kilit durumu; VIN yok).
- **Saat "eski / süre bilinmiyor" yapışkanlığı düzeltmesi
  (2026-11-17, 577 test):** Belirti: telefon bağlıyken saat "Kilit
  verisi eski / iPhone'a ulaşılamıyor · son veri süre bilinmiyor"
  gösteriyordu. Kök neden: bağlantı kurulunca önemli durum (ready)
  anında gider ama telemetri henüz yoktur (`telemetryAge=nil`);
  1-2 sn sonra telemetri gelince düzeltici güncelleme 30 sn
  darboğaza takılır, sonra da gösterim değerleri sabitlenince
  parmak izi değişmez → nil snapshot saatte yapışır. Düzeltmeler:
  (1) `importantFingerprint`'e kilit durumu eklendi (nil→bilinen ve
  true↔false geçişi anında gider); (2) saatte saat sapmasından
  doğan küçük negatif yaş 0'a kelepçelendi ("süre bilinmiyor"
  yazmıyor); (3) metinler dürüstleştirildi: reachable=false normal
  arka plan davranışı olduğundan "ulaşılamıyor" yerine "iPhone
  uygulaması arka planda · son veri X" ve "Komut için iPhone
  uygulaması açık olmalı".
- **Zayıf sinyalde yeniden bağlanma yumuşatması (2026-11-17,
  576 test):** Cihaz kanıtı (ort. −93 dBm, zayıf %100) döngünün her
  dakika tekrarlandığını gösteriyordu; gece boyu radyo/pil yükü.
  `BleReconnectPolicy`'e derin zayıflık kademesi eklendi: 3+ ardışık
  zayıf kopmada 60 sn (mevcut), **5+ ardışıkta 120 sn**. Ön plana
  gelme/kararlı bağlantı sayaçları sıfırladığından kullanıcı etkileşimi
  ve yaklaşma anında toparlanma korunur. Komut akışına etkisi yok.
- **Saat: şarj hedefi gözcüsü + kurtarma onayı + bağlantı sesi
  (2026-11-17, 574 test):** (1) `WatchSnapshot`'a `chargingActive`/
  `chargingTargetPercent`/`chargingStartedAt` eklendi (eski snapshot
  kayıpsız açılır). Saatte şarj banner'ı ("Şarj sürüyor · %x · hedef %80
  · kalan %y"); hedefe ulaşıldığında saatte yerel bildirim + haptik —
  oturum başına bir kez (dedupe anahtarı oturum başlangıcını içerir,
  VIN yok; Core `ChargingTargetPolicy` ile aynı taban). (2) Sessiz
  kurtarma bitip READY'ye geçince tek `.success` haptiği. (3) Bağlantı
  duyurusu: READY'ye geçişte (false→true) sesli bildirim ("Araç
  bağlandı") + haptik; 90 sn sönümleme; ses yalnız saat uygulaması
  arka plandayken duyulur (platform davranışı — ön planda haptik kalır).
  (4) `NotificationPoster` saat hedefine pbxproj'dan eklendi (watch
  build'i bu dosya olmadan derlenemiyordu).
- **Saat bağlantı metni katmanlaması + kuyruklu tazeleme (2026-11-17,
  574 test):** (1) "Kopma" algısı için metin netleşti: telefon uygulaması
  arka plandayken WCSession `reachable` false olur (platform davranışı);
  saat artık "iPhone uygulaması arka planda; açınca tazelenir" der.
  (2) Tazeleme isteği canlı bağlantı yoksa `transferUserInfo` ile
  **kuyruklu** gönderilir — telefon uygulaması uyandığında teslim
  edilir (`didReceiveUserInfo` işleyicisi + `refreshHandler`).
  KOMUTLAR kuyruksuz kalır (eski komut asla iletilmez invariant'ı
  korunur). (3) Gösterim tazeliği komut eşiğinden ayrıldı: komut 15 sn
  (değişmedi), gösterimde 15–45 sn "bekleniyor" der (imzalı telemetri
  ~30 sn dönemli; sağlıklı bağlantıda "eski" flap yapmaz), 45 sn üstü
  "eski". `displayStale` + `lockText`/`lockSymbol`/`connectionText`
  katmanları saate uygulandı.
- **Saatte "Son görülme" + oturum kalitesi (2026-11-17, 574 test):**
  Saat metrik ızgarasına iki satır eklendi: "Son görülme" (`3 dakika
  önce · BLE` — BLE telemetrisi ile son bilinen bulut anlık görüntüsünün
  en yenisi, `LastSeenSummary`) ve oturum kalitesi özeti (`8 oturum ·
  2 zayıf · ort −93 dBm` — `BleSessionQualitySummary`). Telefon
  `publishWatchSnapshot`'ta üretir; `WatchSnapshot`'a `lastSeenText`/
  `sessionQualityText` alanları eklendi (eski snapshot'lar
  `decodeIfPresent` ile kayıpsız açılır; alanlar display fingerprint'te).
  Hiç veri yoksa saat "—" gösterir; asla "0 dakika önce" yazılmaz.
- **Saatten yakınlık otomasyonu anahtarı (2026-11-17, 572 test):**
  Saat uygulaması otomasyonu artık görüntülemekle kalmayıp açıp
  kapatıyor. Kanal: `WatchLink` komut isteklerine `proximityOn`/
  `proximityOff` eylemleri — aynı ömür (15 sn) + VIN eşleşme kontrolü;
  **araç komutu değildir** → `canSendVehicleCommands` şartı istenmez.
  iPhone: `ToqdasApp.proximityToggleHandler` panodaki
  `setProximityEnabled`'e delegasyon; `setProximityEnabled` artık
  `Bool` döner (kalibrasyon geçersizse açma reddedilir ve saat
  "kalibrasyon kontrol edin" der). Saat: durum satırı + Aç/Kapat
  düğmeleri, kendi onay diyaloğu ("araç komutu göndermez"), haptik ve
  sonuç metni mevcut desenle. Core: `WatchProximityAutomationAction`
  (parse/confirmation/result metinleri, 2 testli). Dürüstlük: açmak
  hiçbir komut göndermez; "gönderilmedi" metinleri açık.
- **Klima denetimi (2026-11-17, 570 test):** Uzaktan klima akışı
  gözden geçirildi; sağlamlıklar korundu (komut öncesi 90 sn tazelik
  sorgusu, tek uçuş kilidi, retry yok, 16–30 °C çift doğrulama, 240 sn
  akış okuması). Düzeltmeler: (1) araç değişince klima durumu/hedefi
  sıfırlanıp yeni araçtan yüklenir — eski aracın "taze" durumuyla yeni
  araca komut gitmesi engellendi; (2) `refreshClimate`/`toggleClimate`/
  `applyClimateTemperature` VIN'i çağrı başında yakalar — işlem sürerken
  araç değişse de yanıt karışmaz; (3) sıcaklık uygulaması artık
  `COMPLETED` sonrası tek okumayla doğrulanır (±0,25 °C tolerans),
  toggle ile aynı dürüstlük; (4) VoiceSheet alt yazısı güncellendi
  ("klima durumu sesli sorulabilir, komut panodan verilir").
- **Son görülme (2026-11-16, 570 test):** Genel Bakış sekmesinin üstünde
  kart: araçla en son iletişimin zamanı ve kanalı — BLE telemetrisi ile
  bulut `updatedAt`'ın **en yenisi** ("1 dakika önce · BLE" / "2 saat
  önce · bulut" / "az önce"). Hiç iletişim yoksa "Araç henüz görülmedi"
  (asla "0 dakika önce" yazılmaz). Core: `LastSeenSummary.make` (en yeni
  kanal seçimi + göreceli zaman kovaları, 2 testli). Tahmin yok: yalnız
  kayıtlı iletişim zamanı söylenir.
- **Şarj hedefi (2026-11-16, 568 test):** Şarj sekmesinde seçim kartı
  (Kapalı / %50 / %80 / %90, VIN başına `toqdas.charging.target.<vin>`).
  Canlı şarj kartında "Hedefe kalan (%80)" satırı; hedef aşılınca
  **oturum başına bir kez** yerel bildirim (anahtar oturum başlangıcını
  içerir: `toqdas.chargingtarget.notified.<vin>.<başlangıç>.<hedef>`,
  günlük `NotificationDedupe` ile). Dürüstlük: uygulama araca durdurma
  komutu göndermez — bildirim ve kart metni bunu açıkça söyler; eksik
  yüzde asla "ulaşıldı" üretmez. Core: `ChargingTargetPolicy` (remaining/
  reached) + `ChargingTargetStore`, 3 testli.
- **12 V trendi (2026-11-16, 565 test):** Sağlık sekmesinde 3 günlük metin
  satırı 7 günlük mini bar grafiği + trend satırına yükseldi. Core'da
  `AuxiliaryBatteryTrend.make`: bilinen günler arasında net fark ±3 puan
  bandının dışına çıkarsa yön üretir (düşüş / kararlı / toparlanıyor),
  tek bilinen gün trend üretmez; eksik günler nil ("bilgi yok" ≠ 0).
  Özet satırı: "−8 puan, düşüş eğilimi · en düşük %72 / en yüksek %80".
  Düşük akü bildirimi (zayıf/kritik, günde bir, time-sensitive kritik)
  aynen korunur — uyarı zaten vardı, bu tur yalnız trend/görsel ekledi.
- **Şarj geçmişi (2026-11-16, 562 test):** tamamlanan her şarj oturumu
  `ChargingHistoryEntry` olarak kayda yazılır (en yeni sonda, en fazla 20):
  başlangıç/bitiş, ilk/son yüzde, oturum sonunda gözlemlenen hız. Hız
  geçmişte oturumun **tamamının** eğiminden gelir (canlı karttaki 15 dk
  penceresinden farklı; kısa oturumlar böylece ölçülebilir). Eski kalıcı
  kayıtlarda `history` anahtarı yoktur; `decodeIfPresent` ile kayıpsız
  açılır. Şarj sekmesinde canlı kartın altında "Şarj geçmişi" kartı: son
  8 oturum (tarih aralığı · süre · %başlangıç → %bitiş · hız), ölçülemeyen
  değer "—". Enerji (kWh) telemetrisi olmadan enerji gösterilmez.
- **Bağlantı sağlığı kartı (2026-11-16, 558 test):** `BleSessionQuality`
  verisi artık ekranda: Komutlar sayfasında "Bağlantı sağlığı · son
  oturumlar" bölümü — kayıtlı oturum sayısı + zayıf (ort. −85 dBm altı)
  oturum sayısı, ortalama süre, ortalama RSSI, en sık kopma nedeni ve son
  6 oturumun satırları (tarih · süre · min/ort/maks RSSI · neden).
  Özetleme `BleSessionQualitySummary.make` ile Core'da, 3 testli; eksik
  veri `—`. 3 konum sinyal testinde bölüm ekran görüntüsüyle kanıtlanır.
- **Yakınlık karar sağlığı (2026-11-16, 555 test):** 22:26–22:28 cihaz
  kanıtı: RSSI −65…−80 zıplarken tek örnek "uzaklaşma" üretti, 5 kilitleme
  akışı başladı; komutlar araca ulaştı (ack) ama kapı açıkken araç
  kilitlemedi, doğrulama 6 sn'lik pencerede hiç imzalı durum görmedi.
  Düzeltmeler: uzaklaşma kararı 2 ardışık örnek ister (yaklaşma hızlı
  kalır); otomatik kilitlemeler arası 60 sn pencere (geofence dahil);
  doğrulama penceresi 35 sn (bir tam imzalı durum dönemi); bildirim
  metni kapı/bagaj açık bağlamını söyler.
- **Yakınlık eşiği ve otomatik açma (2026-11-19, 654 test):** Cihaz
  kaydı: 22:00:35'te −76 dBm yaklaşma açma gönderdi (ack); 5 sn sonra
  −84 dBm uzaklaşma sayıldı. Araç kapı açılmadığı için ~30 sn sonra
  kendini kilitledi; kullanıcı kapıda kilitli kaldı. Düzeltmeler:
  eşik marjı ±3 → ±7 (16 dB kalibrasyonda 6 dB yerine 14 dB ölü bant);
  uzaklaşma 4 ardışık örnek + 8 sn (hızlı/agresif 6 sn); otomatik
  açmadan 32 sn sonra telefon hâlâ yakın ve araç kilitliyse **tek**
  yeniden açma; açmadan sonra 90 sn kilitleme grace'i (kapı açılırsa
  grace biter); guard reddi nedeniyle loglanır.
- **Bildirim penceresi (2026-11-16, 554 test):** zayıf sinyal döngüsünde
  otomatik komut başarısızlığı dakikalar içinde 5 bildirim üretmişti
  (cihaz kanıtı: 22:26–22:28). `NoticeThrottle`: aynı araç × eylem ×
  başarısızlık türü 10 dakikada en fazla bir bildirim; tekrar sessizce
  kayda geçer, ilk uyarı gecikmez. Onarım kaydı aynı akşam temizlenmiş
  (`repair_cleared` dolaylı: kayıt yok) ve araç doğrulama anahtarını
  sunmaya başlamış.
- **Canlı şarj gözlemi (2026-11-16, 550 test):** Şarj sekmesinde "Canlı şarj
  gözlemi" kartı: doluluk, menzil, geçen süre (uygulama açıkken ölçülür),
  gözlemlenen yüzde hızı (son 15 dk eğim) ve tahmini bitiş. Dürüstlük
  kuralları: kWh/kW telemetrisi olmadığı için enerji gösterilmez; "kalan
  süre" ile "tahmini bitiş" tek hız tabanından üretilir (resmi uygulamadaki
  çelişki kopyalanmaz); eksik veri "—". Oturum `toqdas.charging.session.<vin>`
  ile kalıcıdır; VIN yalnız depolama anahtarında.
- **Sahte onarım düzeltmesi (2026-11-15, 541 test):** zayıf sinyaldeki
  `encryptionTimedOut` hatası eşleşme kaybı sayılmıyordu; kullanıcı anahtar
  sağlamken onarım akışına itiliyordu. Artık sinyal hatasıdır ve otomatik
  yeniden bağlanma dener; yalnız `peerRemovedPairingInformation` ve ATT
  `insufficientAuthentication` onarım gerektirir.
- **Tanı özeti betiği (2026-11-15):** `Scripts/tani-ozet.py` cihazdan plist
  çekip anahtar/onarım, BLE oturum kalitesi, sinyal/kopma ve saat eşitleme
  durumunu tek tabloda özetler; fiziksel doğrulama turlarında kullanılır.
- **Zayıf sinyal dayanıklılığı (2026-11-15, 540 test):**
  - `BleTimeoutPolicy`: RSSI < −85 dBm'de el sıkışma/komut bekleme süresi
    ×1,5 (üst sınır 20 sn); güçlü sinyalde davranış değişmez.
  - `BleSessionQuality` (`toqdas.ble.session.v1`): oturum süresi ve
    min/ort/maks RSSI + kopma nedeni; konum karşılaştırması için.
- **Saat eşitleme tanısı (2026-11-15, 533 test):**
  - Telefon `WCSession` “Watch app is not installed.” hatası verdiğinde bunu
    yalnız konsola yazıyordu; saat verisi sessizce donuyordu. Artık son
    gönderim sonucu `toqdas.watch.sync.v1`e yazılır (`installed/paired/
    reachable` dahil).
  - Saat uygulaması öne geldiğinde bayat veriyi otomatik tazeler; saat
    complication'ı 1 saatten eski veriyi “Eski veri” olarak işaretler
    (`WatchSnapshot.isStale`).
- **Bayat onarım kaydı (2026-11-15, 529 test):**
  - Başarılı kimlik doğrulamada (`ready`) `PairingRepairStore` temizlenir;
    önceden kayıt silinmediği için her açılışta `repair_restored` oluyordu.
- **Onarımın kendisi kilitleniyordu (2026-11-14, 529 test):**
  - `checkKeyIdentity` açık onarımda da eski parmak izini görüp duruyordu;
    “Yeniden eşleştir” hiçbir zaman sunucuya ulaşmıyordu. Artık
    `blocksAuthentication(isExplicitRepair:)` ile açık onarım geçer, yeni
    parmak izi sertifika alındıktan sonra yazılır.
  - `Core/KeyAudit` son 20 anahtar olayını sebep/status ile saklar.
- **Anahtar sürekliliği kök nedeni (2026-11-14, 526 test):**
  - `Keychain` anahtarı `WhenUnlocked` ile saklanıyordu; arka planda kilitli
    cihazda okunamayınca sessizce yeniden üretiliyor ve araç eşleşmesi
    bozuluyordu. Artık `AfterFirstUnlock` + yalnız `errSecItemNotFound`da
    üretim (`PhoneKeyStore.canGenerate`); kilitli durum onarım açmaz.
- **Dijital anahtar kalıcılığı (2026-11-13, 520 test):**
  - `Core/CertificateProvenance` (saf, testli): sertifikanın kaynağı
    (`reused` / `refreshed` / `issued`) VIN başına kaydedilir; pano bunu
    “yeniden kullanılıyor · N gün geçerli” diye gösterir.
  - `CertificateCache` doğrulama hatasında kaydı silmiyor; yalnız kesin
    süresi dolmuşsa siliyor. Anahtar kaybı `KeyIdentity.missing` ile onarım
    akışına gider — sessiz yeni anahtar/yeniden eşleştirme yok.
- **Sahiplik çakışması tanısı (2026-11-13, 516 test, `c1f27d8`):**
  - `Core/ClaimResponseShape` (saf, testli): `ClaimCarToUser` yanıtının
    yalnız alan adları/tip/uzunlukları kaydedilir (`toqdas.claim.shape.v1`);
    değer yazılmaz. Sunucu başka telefonun kimliğini paylaşmadığı için uyarı
    metni de bunu açıkça söyler (taşı / davet iste).
- **İyileştirme turu (2026-11-12, 435 test):**
  - Eşleştirme bekleme UI'da açık: `BleConnection.State.isPairingWait`
    (yalnız `vehicleKeyMissing`), Dashboard başlığı
    "Araç eşleştirmesi bekleniyor · araç ekranından eşleştirmeyi başlat",
    durum rengi turuncu (`ea81893`).
  - Zayıf sinyalde BLE geri çekilme: son RSSI < −85 dBm → temel gecikme
    ×2, üst sınır 30 sn; güçlü/bilinmeyen sinyalde davranış birebir.
    Android .57'nin "taze uygun reklam + backoff" kapısı felsefesinin
    iOS karşılığı; doğrudan yeniden bağlanma kısayolu değişmedi (`68994b0`).
  - Saat snapshot darboğazı: `Core/WatchSnapshotThrottle` — gösterim
    değişimi 30 sn minimum aralığa sıkıştırılır; önemli alan (ready/
    bleState/komut sonucu/yeniden bağlanma) anında geçer; zaman damgaları
    parmak izine girmez (`e1d344a`).
  - Tanı günlüğü paylaşımı: `BLEDiagnosticLogExporter.text` (zaman
    damgalı olaylar; boş günlükte "kayıt yok") + CommandView ShareLink (`85e69e4`).
  - Widget 12 V son 7 gün mini-grafik: `AuxiliaryBatteryHistory.numericValues`
    + `VehicleWidgetSnapshot.auxiliaryHistoryPercents` (VIN'siz, eski
    önbellek uyumlu) + medium boyutta 7 çubuk; eksik gün çukur/"bilgi yok",
    gerçek 0 korunur (`cbacb1b`).
- `BLEDiagnosticStore` … `BLECommandRejection` ve `BLECommandReceipt` aşamaları eklendi.
- `VehicleTelemetry` için tip veri kümesi eklendi; görev hatası/TODO kalıntısı
  temizlendi.
- Saat komut sonucuna kısa dokunsal geri bildirim veriyor; "forwarded" bildirim
  tipindedir ve başarılı komut demek değildir.
- `ProximityCycleGuard` (Android 1.0.24.57 paritesi): uzak↔geri-yaklaşma
  döngüsünde açma tek biletle sınırlı; eski/geçersiz ölçüm veya başarısız
  gönderim bileti iptal eder ve 30 sn guard devreye girer. Karar çekirdeği
  birim testli; komutun sonucu imzalı telemetriyle doğrulanmaya devam eder.
- `ProximityLatencyMeter` (Android .57 latency paritesi): yaklaşma karar
  gecikmesi yalnızca yerel ölçülebilir kanıtlarla raporlanır — döngü tabanı
  (etkinleştirme/uzaklaşma teyidi/fresh cycle) → karar süresi (ms), pencere
  örnek sayısı ve profilin beklenen karar penceresi (gerekli örnek × RSSI
  aralığı). Ölçüm tanı ekranında "Yaklaşma kararı" satırında görünür; araç
  tarafı ACK süresi ölçülmez, arka plan gecikmesi raporlanmaz. Eksik ölçüm
  "—" kalır, asla 0 yazılmaz.
- Oto kilit sesli komutu (Android `set_automatic_lock` paritesi):
  `VoiceCommand.automaticLock(on:)` + deterministik algılama
  ("oto/otomatik/otomotik" × "kil-" önekli kelime, ekli biçimler dahil) +
  politika onay kapısı. Araç komutu göndermez; yakınlık otomasyonu anahtarını
  onaylı olarak yönetir. Bağlantı/tazelik kapısına takılmaz, çünkü hedefi
  cihaz tarafı bir ayardır.
- Boot-parite arka plan (Android .57 parite, iOS kısıtlarıyla kısmi):
  iOS'ta boot alıcısı yoktur; karşılık CBCentralManager state restoration
  (restore identifier `com.toqdas.ios.central`). `BleRestorePlan` restore
  olayında üç yol verir — sistem bağlı oturum verdimiyse `resumeSession`
  (CoreBluetooth garantisiyle `connect(connected)` → `didConnect` akışı,
  el sıkışma sıfırdan değil), kopuksa mevcut `reconnect` politikası, yoksa
  normal başlangıç. Plan asla komut göndermez (`sendsCommand` invariant
  testli). Sınır: kullanıcı uygulamayı sweep-kill ile kapatırsa iOS
  restoration teslim etmez; Android otomatik servis başlangıcı bu senaryoda
  daha güçlüdür. Fiziksel araçla doğrulama bekliyor.
- Widget'a son komut sonucu: `VehicleCommandStatus` (etiket + zaman +
  doğrulama durumu) app group'ta VIN'siz tutulur; orta boyut widget'ta
  "Son komut: … · doğrulama yok/doğrulandı" satırı. "Başarılı" nitelemesi
  yazılmaz; kesinlik yalnız imzalı telemetri doğrulamasıdır. 24 saatten eski
  kayıt ekranda çıkarılmaz.
- Uygun aralık otomatik önerisi: `ProximityAutoCalibrationSuggester`
  dijital anahtar bağlı GATT RSSI akışında kararlı yakın/uzak kümeleri
  (5 örnek, ±2 dBm, fark ≥14 dBm) gözleyip **öneri** bildirimini kaldırır
  ("Uygun yakınlık aralığı algılandı", VIN'siz). Öneri kalibrasyonu yazmaz,
  otomasyonu açmaz; onay hâlâ yakınlık kartındaki ölçüm düğmelerinden
  geçer.
- 12 V akü günlük geçmişi (Android `aux_history` paritesi):
  `AuxiliaryBatteryHistory` — gün başına en güncel ölçüm, 30 gün üst sınırı,
  eksik gün `—` (asla 0 değil; gerçek 0 `%0`), geriye yazım engellenir.
  Sağlık kartında "Son 3 gün (12 V)" satırı; kayıt yalnız taze telemetriyle.
- Saatte son komut sonucu: `WatchSnapshot.lastCommandText` — metin iPhone
  tarafında kurulur (etiket · doğrulama · saat), 24 saatten eski kayıt
  widget kuralıyla süzülür; saat yalnız gösterir, VIN/içerik ayrıntısı geçmez.
- Sesli oto kilit süre tercihi (Android `set_automatic_lock.autoOff*`
  paritesi): `VoiceCommand.autoOff(enabled:minutes:)` — "oto kilit 20
  dakika" süre (1–1440, dışı reddedilir), "oto kilit süresiz / sayacı
  kapat" sayaç kapama, "sayaç aç" açma. Yalnız belirtilen alan değişir;
  ana "oto kilit aç/kapat" davranışı korunur. Sayaç yerel tercihtir,
  araç komutu gönderilmez; sayaç kapalıysa durum dürüstçe söylenir.
- EPDK sesli `nearby_stations` veri hattı tamamlandı: kayıtlı katalog
  özeti (istasyon sayısı + saat) sesli yanıtta gerçek veriyle söylenir,
  tazeleme arka planda rate-limit'e saygılı `load()` ile tetiklenir.
  Telefon konumu paylaşılmadığı için mesafe sıralaması yapılmaz ve bu
  dürüstçe söylenir (Android 5 km açma davranışı taşınmaz).
- 12 V akü düşük uyarısı: `AuxiliaryBatteryPolicy` (kritik ≤%25, uyarı
  ≤%40) eksik/geçersiz telemetride uyarı üretmez ("bilgi yok" ≠ uyarı;
  gerçek 0 kritiktir). `VehicleHealthCard` kartın en üstünde renkli,
  kenarlıklı ve erişilebilir bandı gösterir; sesli `auxiliaryBattery`
  yanıtı düşük değerlerde "Dikkat/Not" tonu verir. iPhone yerel bildirimi:
  yalnız taze telemetri güncellemesinde, ciddiyet başına günde bir kez,
  VIN'siz anahtar/metin (lastik uyarısı deseni).
- EPDK istasyonu sesli sorgusu (Android `nearby_stations` paritesi):
  `VoiceCommand.nearbyStations` salt okunur niyeti; "istasyon bul / ara /
  yakındaki istasyonlar" ayrıştırılır, politika EPDK sekmesine yönlendirir.
  Ses verisi okumalı istasyon listesi veri hattına bağlı değildir; sonraki
  adım öneri.)
- UI testleri: `-uiTestFixture` ile ağa çıkmadan pano açılabilir; komutun kapalı
  olma nedeni test edilir.
- Üst araç kartı semantik fonlara geçirildi; Dynamic Type ile birlikte ölçeklenir.
- `CloudSnapshotStore`: bulut telemetrisi VIN bazlı önbelleğe alındı; soğuk
  başlangıçta pano son bilinen değerle açılır, araç seçimi ve çıkışta
  karışma/sızıntı önlenir. `KeyValueStore` protokolü `GaragePreferences`
  içinden `Core/KeyValueStore.swift`'e taşındı.
- Önbellekten açılan pano, üst kartta veri yaşını dolaysız yazar
  (`Güncellendi HH:mm · N dk/sa önce`); 5 dakikanın altındaysa yalnız saat
  görünür ve yan etkiler (lastik uyarısı, sürüş kaydı) eski değerle
  tetiklenmez.
- Widget tazelik rozeti test edilebilir `VehicleWidgetSnapshot.freshnessText`
  hesaplamasına taşındı: BLE yoksa bulut telemetri zamanı (`Bulut · HH:mm`)
  gösterilir; canlılık iddiası yalnız canlı BLE için korunur.
- `BLETransport` merkezi (central) yaşam döngüsü ayrıldı; `BleConnection`
  hâlâ servis/karakteristik keşfi, yazma kuyruğu ve el sıkışmayı taşıyor.
- `BLETransporting` protokolü ve `FakeBLETransport` ile radyo/tarama testleri
  eklendi.
- `BLEIssue` eklendi; `BleConnection.State.failed` artık serbest metin yerine
  tipli hata nedeni taşıyor.
- `BLECommandReceipt` eklendi; komutlar `sıraya alındı → gönderildi → araç
  aldı → doğrulandı/başarısız` aşamalarıyla izleniyor ve `CommandView` içinde
  gösteriliyor.
- Son 20 komut `BLECommandHistoryStore` ile kalıcı saklanıyor; geçmiş
  `CommandView` içinden görüntülenip temizlenebiliyor.
- `CertificateLifecycle` eklendi; sertifika son 24 saatte yenilenmeye çalışılıyor,
  yenileme başarısız olursa süresi dolana kadar önbellekteki sertifika kullanılıyor.
  `CommandView` kalan süreyi ve yenileme gereksinimini gösteriyor.
- `NetworkRetryPolicy` eklendi; GET/HEAD isteklerinde geçici ağ hataları ve
  5xx/429 için sınırlı geri çekilme uygulanıyor. 401 alınan yetkili istek bir kez
  oturum yenilemesiyle tekrarlanıyor; POST komutları ağ hatasında otomatik
  tekrarlanmıyor.
- Saat, son gösterim anlık görüntüsünü kendi `UserDefaults` alanında saklıyor;
  iPhone erişilemezken son bilinen değerleri yaşıyla gösteriyor. Komutlar hâlâ
  iPhone bağlantısı ve taze telemetri gerektiriyor.
- Erişilebilirlik: alt sekmeler seçili durumu VoiceOver'a bildiriyor, sertifika
  durumu etiket/değer olarak okunuyor ve sesli asistan nabzı Hareketi Azalt
  açıkken duruyor. Ayrıntılar `Docs/Erisilebilirlik.md` içinde.
- Lokalizasyon: kullanıcıya gösterilen ondalıklar `TurkishFormat.decimal` ile
  virgüllü, binlikler noktalı; `ExperienceFormat` ve kritik kartlar aynı kaynağı
  kullanıyor. Teknik/protokol biçimleri `en_US_POSIX` olarak ayrıldı. Ayrıntılar
  `Docs/Lokalizasyon.md` içinde.
- Gizlilik: uygulama, watch ve widget hedeflerine `PrivacyInfo.xcprivacy`
  eklendi; UserDefaults ve dosya zaman damgası erişim gerekçeleri bildirildi.
  Veri akışı ve App Store öncesi eksikler `Docs/Gizlilik.md` içinde.
- Faz 1 (Android .57.18 parite): `BleStatusWatchdog` (Android `j4` paritesi —
  15 sn eşikler, `stale_telemetry_reconnect`/`first_status_timeout`, 3 deneme
  eşiği; etiketler gösterim/günlük amaçlı, davranış `BleReconnectPolicy`'de)
  + 6 test. Watch P1.1: 12 V metnine `AuxiliaryBatteryPolicy` renk bandı
  (≤%25 kırmızı, ≤%40 turuncu; widget ile aynı kural). P1.3: kritik 12 V
  bildirimine `interruptionLevel = .timeSensitive` (saatte haptikle düşer;
  Critical Alerts yetkisi yok). Karşılaştırma raporu `Docs/Parite-Android57.18-iOS.md`.
  Test sayısı 369 → 375. Gözcü `BleLinkCoordinator`'a bağlandı (`ble_watchdog ·`
  önekiyle tanı günlüğü; etiket değiştiğinde yazar, bağlantı eylemi tetiklemez).
- 12 V metin formatı tek kaynağa alındı (`AuxiliaryBatteryPolicy.percentText`
  — geçersiz değer `nil`, çağıran "—"/"—%" gösterir); saat, widget, pano ve
  uygulama menü çubuğu aynı yardımcıyı kullanır (+2 test). UserDefaults
  anahtar biçimleri `App/StorageKeys.swift`'te tek kaynağa alındı.
- Test edilebilirlik temeli: `SessionStoring` protokolü (SessionStore
  Keychain'den arayüze ayrıldı) ve `ToggAPIClient` protokolü eklendi;
  `ToggAPI`'nin init'ine URLSession/SessionStore enjeksiyonu açıldı
  (varsayılanlar üretim davranışını korur); `BleLinkCoordinator` api
  bağımlılığı protokole genişletildi. Not: App katmanı birim testleri için
  Xcode birim test hedefi gerekli (Tests/ yalnız Core SPM) — ayrı iş.
- DashboardView bölünmesi Faz A: 8 alt tip saf taşıma ile kendi dosyasına
  alındı (`App/Dashboard/`: Header, VehicleVisualCard, QuickActionButton,
  PremiumControlsSection, ClimateCard, VehicleHealthCard, BLESetupGuideSheet;
  `App/LoginView.swift`). Yalnız erişim düzeyi açıldı (`private struct` →
  `struct`, `DashboardCommand` dahil); davranış/yeniden adlandırma yok.
  `DashboardView.swift` 3592 → 2567 satır. Faz B (ViewModel'e iş mantığı)
  ayrı oturumda.
- Faz B1 (iş mantığı Core'a): `NotificationDedupe` (anahtar başına günde
  bir kez bildirim; aux/tire/bakım tek kaynağı) ve
  `AuxiliaryBatteryHistoryStore` (12 V geçmiş kalıcılığı, `KeyValueStore`
  enjeksiyonu) eklendi (+10 test, bozuk veri boş geçmiş döner);
  `KeyValueStore` protokolüne `object/integer/data` üyeleri eklendi.
  DashboardView ve MaintenanceNotifier yeni tiplere bağlandı; davranış
  birebir korundu (bakımda kayıt yalnız başarılı gönderimde). Test 377 → 387.
- Faz B2 (kalıcılık store'ları): `ProximitySettings` (profil, yakın/uzak
  kalibrasyon, oto-kapanma tercihi/deadline kalıcılığı; anahtar biçimleri
  tek kaynak, byte-identical) ve `ClimateSettings` (klima hedef sıcaklık
  kalıcılığı, `hasTarget` ile "ilk hedef alma" kararı korunur) Core'a
  alındı (+9 test); `StorageKeys` ince delegasyona çevrildi;
  DashboardView'daki tüm yakınlık/klima `UserDefaults` çağrıları yeni
  store'lara bağlandı. Açma/kapama (`enabled`) durumu `GaragePreferences`
  kaynağında kaldı. Test 387 → 396.
- Faz B3 (gönderim birleşimi): `NotificationPoster` — yerel bildirim
  gönderiminin tek noktası. `NotificationPosting` protokolü (testte sahte
  merkez) + `SystemNotificationPoster` (UNUserNotificationCenter
  sarmalayıcı) + `post(draft:using:onSuccess:)` (içerik kurulumu,
  gönderim, yalnız başarıda geri çağrı). 4 gönderim noktası bağlandı:
  DashboardView (tire/12 V/kalibrasyon önerisi), `MaintenanceNotifier`
  (kayıt yalnız başarıda korunur), `ChargingBudgetNotifier` (izin akışı
  korunur). Bildirim kararı çağırandadır; +5 test. Test 396 → 401.
- Tanı: ham sürüş modu değeri (`vehicleInfo · driveMode=...`) tanıya
  yazıldı; sürüş modu uyuşmazlığı tanı ekranından doğrulanabilir.
- keyDiscovery Faz D1 (Core politikası): `KeyDiscoveryPolicy` +
  `KeyDiscoveryCandidate` — Android `.57.18` `Q4.java` kuralları saf
  mantık olarak taşındı: VIN-ad eşleşmesi ("MY T-SAS <son 8/son 6/tam
  VIN>", [A-HJ-NPR-Z0-9]{17}), aday geçerliliği ve öncelik metinleri
  (VIN-ad > kayıtlı adres > servis > genel ad), seçim tazeliği (tarama
  ≤12 sn, seçim penceresi 120 sn, 128 ham/32 geçerli aday limiti) ve
  K00–K07 durum kodları. Aday seçimi **araç komutu göndermez**
  (Android invariant'ı). +10 test. Test 401 → 411.
- keyDiscovery Faz D2 (aday seçim akışı): `KeyDiscoverySession` (saf
  oturum durumu: katalog, 12 sn tarama penceresi, 120 sn seçim
  tazeliği, 128 ham/32 geçerli limit, K-kodları; tazelik tarama
  bitişini izler) + `KeyDiscoveryView` (SwiftUI sheet: Tara → geçerli
  aday listesi → Seç → Bağlan). `KeyDiscoveryScanner` ayrı
  `CBCentralManager` örneğiyle gözlem toplar, `BleConnection`'ın
  otomatik bağlantı akışına dokunmaz; "Bağlan" mevcut el sıkışma/
  anahtar öğrenme akışını başlatır (`connect(to:)`). DashboardView'a
  "Cihaz ortamında aday seç" girişi eklendi (bağlantı yokken görünür);
  `BleConnection.lastConnectedPeripheralIdentifier` salt-okunur açıldı
  (kayıtlı adres kanıtı). +9 test. Test 411 → 420.
- Proje değerlendirme raporu: `Docs/Proje-Degerlendirme-2026-11.md`
  (mimari/kalite/test/arayüz; App katmanı test ve DashboardView bölünmesi
  sonraki işler).

- **UI test kapsamı genişletildi (2026-11-13, 19 UI testi):**
  `UITests/ToqdasUITestSupport.swift` ortak altyapı (fixture başlatma,
  etiket/türden bağımsız sorgu, koşula bağlı kaydırma; sabit `sleep` yok)
  + dört yeni dosya: `ToqdasFlowTests` (sekmeler, telemetri, sağlık kartı,
  Trugo), `ToqdasCommandTests` (komut kapısı, devre dışı komut, menü),
  `ToqdasGuideTests` (senaryolar rehberi + kalibrasyon sheet'i),
  `ToqdasAccessibilityTests` (44 pt, VoiceOver, XXXL Dynamic Type).
  App tarafında yalnız erişilebilirlik kimlikleri eklendi
  (`tab.*`, `header.menu`, `guide.close`, `proximity.*`). UI testinin
  bulduğu gerçek eksik: sekme düğmelerinin erişilebilirlik çerçevesi
  34,7 pt'ti — 44 pt `minHeight` içerik VStack'inde kalıyordu, düğmeye
  taşındı. Koşu: 19/19 yeşil, 190 sn. Birim test sayısı değişmedi.

- **Navigasyon dumanı (2026-11-13, 27 UI testi):** `ToqdasNavigationTests`
  (8 test) — Sesli Asistan, BLE kurulum rehberi, Aday Seç, Bluetooth
  taraması sheet'leri; Araç detayı, Servis kartı, Seyahatname ve
  Bildirimler & Destek ekranları açılıp panoya dönülüyor. Ağ/oturum yok;
  ekranlar dürüst boş/hata durumunda açılıyor. Yüzey kapsamı 8/17 → 16/17
  (%94); tek eksik `ChargingStationsView`. Koşu: 27/27 yeşil.

- **Erişilebilirlik denetimi (2026-11-13, 31 UI testi):** `ToqdasAccessibilityAuditTests`
  (4 test) — Genel Bakış, üç sekme, rehber ve komut sheet'inde
  `performAccessibilityAudit` (dokunma hedefi, etiket, kırpılma, trait).
  Keşif koşusu 165 bulgu verdi; 17'si düzeltildi (4 düğme 44 pt, 5
  dekoratif ikon gizlendi, menüye "Menü" etiketi, araç başlığı 2 satır,
  komut sheet'i satır içi başlık). Dynamic Type (xxxLarge sınırı) ve
  kontrast (tokenlar elle AA üstü) bilinçli kapsam dışı. Koşu: 31/31.

- **Görünüm tercihleri ve oturum (2026-11-13, 35 UI testi):**
  `ToqdasSettingsTests` (4) — tema (Okyanus) ve düzen (Minimal) seçimi
  yeniden başlatmada korunuyor; Minimal düzende yakınlık kartı gizli;
  menüde VoiceOver tek tema/tek düzen seçili; "Çıkış yap" giriş ekranına
  dönüyor. Test izolasyonu için `-uiTestResetLook` (yalnız DEBUG) tema ve
  düzen anahtarlarını temizler. Koşu: 35/35.

- **CI (2026-11-13):** `.github/workflows/ci.yml` — macOS runner'da
  `swift test` ve duman UI testleri (Smoke + Flow) her push/PR'da;
  gecelik `03:00 UTC` tam 35 testlik paket. Simülatör dinamik seçilir
  (en yeni iOS + iPhone, yoksa oluşturulur), imzalama kapalı, hata
  durumunda `.xcresult` artifact.

- **CI ilk koşu düzeltmesi (2026-11-13, 521 birim testi):** CI UTC saat
  diliminde `TurkishFormatTests.testDateFormatUsesTurkishMonthNames`
  kırılıyordu (beklenen "29 Eki 23:45", alınan "29 Eki 20:45").
  `TurkishFormat.date`'a isteğe bağlı `timeZone` parametresi eklendi
  (varsayılan `.current`, üretim davranışı aynı); test açık saat dilimi
  veriyor ve saat diliminden bağımsız yeni bir test eklendi.
  `TZ=UTC swift test`: 521/521.

- **Ekran nesneleri / POM (2026-11-14, 35 UI testi):**
  `UITests/Screens/ToqdasScreens.swift` — `DashboardScreen`, `MenuSheet`,
  `CommandSheet`, `ScenarioGuideSheet`, `CalibrationSheet`, `LoginScreen`.
  Erişilebilirlik seçicileri tek yerde; testler davranış ve iddia taşır,
  ekran nesneleri iddia içermez. Test iddiaları değişmedi. Koşu: 35/35,
  374 sn.

- **Bütçe ve bakım kartı testleri (2026-11-14, 43 UI testi):**
  `UITests/ToqdasStoreSeedTests.swift` — `-uiTestResetStores` (boş bütçe)
  ve `-uiTestSeedStores` (limit 5.000 ₺, harcama 4.250 ₺; bakım 1.500 km
  ve 900 km) DEBUG hook'ları; her açılışta store'lar temizlenip sabit
  değerler yazıldığı için test sırası sonucu değiştirmez. Boş/dolu bütçe,
  yaklaşan ve gecikmiş bakım olmak üzere 4 test. Tam paket: 43/43 UI,
  529 birim.

- **Düzen varyantları + şarj hesaplayıcı testleri (2026-11-14, 39 UI testi):**
  `UITests/ToqdasLayoutTests.swift` — Sportif düzende kart sırası
  (hızlı kontroller < BLE kartı) ve cam/güvenlik bölümü; Teknik düzende
  "Canlı BLE Tanısı" bloğunun yakınlık kartından önce gelmesi; şarj
  hesaplayıcıda hedef doluluk değişiminin enerji/ücreti yenilemesi;
  varsayım ve "araçta şarj başlatmaz" notu. Hesaplayıcıya erişilebilirlik
  kimlikleri (`calculator.startPercent`, `calculator.targetPercent`,
  `calculator.energy`, `calculator.cost`) ve kaydırıcı etiketleri eklendi;
  üretim davranışı değişmedi. Tam paket: 39/39 UI, 521 birim.

- **Fonksiyon envanteri (2026-11-14):** `Docs/FonksiyonEnvanteri.md` —
  F01–F45 işlev, 8 sistem yüzeyi (widget/watch/Siri/kısayol/deep link),
  A/B/C sınıflandırması ve ilk 10 öncelikli boşluk. Yöntem: statik tarama
  + 35 UI testinin simülatör koşuları. Uygulama ve testler değişmedi.

- **Uzaklaşınca kilitleme bileti (2026-11-17, 588 test):** Kök neden
  kanıtlandı: araç, dijital anahtar (telefon) **güçlü sinyaldeyken**
  kilit komutunu onaylıyor (ack) ama uygulamıyor. Ölçüm (aynı gün,
  araç başı): yakın RSSI −57…−84 aralığında **7/7 kilit reddi**
  (`automatic_command_failed · kilit durumu komut sonrasında
  doğrulanamadı`), uzak −88…−97 aralığında **6/6 uygulama** (imzalı
  telemetriyle doğrulandı). Protokol tarafı temiz: kilit(1)/aç(2)
  paketleri birebir aynı yapı, tek fark kod byte'ı; açma yakında da
  uygulanıyor → ayrım aracın kendi güvenlik kararı. Alternatif çözüm
  `Core/DeferredLockTicket`: kullanıcı panodaki "Uzaklaşınca kilitle"
  düğmesiyle bilet kurar; RSSI ≤ `BleReconnectPolicy.weakSignalThreshold`
  (−85), telemetri ≤15 sn taze ve `isLocked == false` olduğunda **tek**
  `ble.lock()` gönderilir; 10 dk üst sınır, `isLocked == true`/süre
  dolumu/60 sn içinde başka kaynak kilidi → iptal. `AutomaticCommandLedger`
  kaynağına `deferredLock` eklendi (çift komut koruması). Karar saf ve
  testli (9 yeni test).

- **Yaklaş-aç gecikmesi (2026-12-10, 707 test):** Belirti: yaklaşınca
  açmıyor / geç açıyor. Kök neden (kod okuması): telemetri ~60 sn'de bir
  gelirken yaklaşma anında <15 sn şartı sağlanmazsa yaklaşma *tüketiliyor*,
  uzaklaşıp dönmeden tekrar denenmiyordu; ≥120 sn kopmadan sonra araç
  yanında READY olunca uzak taban şartı near örneklerini sessizce yok
  sayıyordu. Düzeltme: `PendingApproach` (Core) yaklaşmayı 90 sn bekletir,
  taze imzalı durum gelince ve telefon hâlâ yakınsa tek karar verir
  (taze kilit şartı gevşemedi). Bağlantı son taze RSSI uzak eşiğindeyken
  koparsa (`proximity_far_by_link_loss`) uzak taban sağlanmış sayılır;
  güçlü sinyaldeki olağan oturum kapanması sayılmaz (tek bilet korunur).
  Yeni tanılar: `proximity_approach_pending/resumed/expired`,
  `proximity_near_ignored`. Araç başı doğrulama bekliyor. Faz 2
  (arka plan yeniden bağlanma) cihaz kanıtından sonra.

- **W5 · Ultra kadran komplikasyonları (2026-12-11, 721 test):** Gösterim
  kararı `Core/ComplicationPresentation` (saf, 14 test): kilit metni/tonu
  (`LockVisual`), eski veride son bilinen kilit + "Eski veri · 1 sa"
  (durum gizlenmez), eksik değer "—" ve boş halka (gerçek %0 korunur),
  şarjda "%64 → %80", satır içi "T10X · Kilitli · %78", metinlerde VIN yok.
  `Watch/Widget/ToqdasWatchWidget.swift` ince görünüm: dikdörtgende araç
  üstten görünümü + kilit, göreli yaş (`Text(_:style: .relative)`);
  zaman çizelgesi `updatedAt + 1 sa` anına ikinci kayıt ekler (uygulama
  açılmadan "Eski veri"). Yeni komplikasyonlar (aynı paket): Batarya,
  12 V, Menzil (dairesel + köşe); ana `kind` "ToqdasWatchWidget" değişmedi.
  Kilitli rengi yeşilden kurumsal turkuaza geçti. Core dosyası yalnız
  saat widget hedefine eklendi. Cihazda (Ultra 2) kadran doğrulaması
  bekliyor.

- **W5.1 · Komplikasyon genişletme (2026-12-11, 738 test):** Cihazda
  "Please adopt containerBackground API" görüldü → tüm widget'lara saydam
  `containerBackground` (watchOS 10+ zorunlu). Yeni **"Toqdas Bilgi"**
  (`AppIntentConfiguration`, `ToqdasGaugeIntent`): 17 gösterge
  (`ComplicationGauge`, rawValue intent'te saklanır — değiştirilmez),
  watchOS düzenleyicisinde `recommendations()` ile her biri ayrı seçenek.
  Halka altında başlık; Kilit dikdörtgeninde "TOQDAS" + 12 V satırı.
  `ComplicationPresentation.tile` (17 test): kapı/bagaj, iç/dış sıcaklık
  (≤3 °C don), şarj (hedefe göre halka), bitiş tahmini (hız >%0,02/dk
  yoksa "—"), klima (yalnız sunucu doğrulaması, 30 dk sonra eski), en
  düşük lastik (düzey iPhone'da kullanıcı eşiğiyle), bakım (500 km uyarı,
  gecikme), km, son komut (doğrulandı/belirsiz/bekliyor), bağlantı,
  yakınlık, son görülme, oturum kalitesi. `WatchSnapshot`'a 9 opsiyonel
  alan (eski yük uyumlu); `complicationCopy` artık lastSeen/sessionQuality
  da taşır. iPhone: `GarageModel.noteClimateVerified` (ClimateViewModel'in
  3 doğrulanmış okumasından), bulut lastikleri `cloud.tires`. Eski tek
  ölçü komplikasyonları kind korunarak başlıklı görünüme bağlandı.
  Tanı: `toqdas.watch.widget.diag.v1` (app group, son 20 satır, VIN yok).

- **W5.2 · Komplikasyon eklentisi çökmesi (2026-12-11):** W5.1 sonrası
  Toqdas komplikasyonları saatte listeden kayboldu. Saat çökme kaydı:
  `ToqdasWatchWidget` açılışta `EXC_BREAKPOINT/SIGTRAP`, satır
  `.configurationDisplayName("Toqdas \(…)")` — interpolasyonlu literal
  `LocalizedStringKey` sayılıyor, WidgetKit reddediyor. **Kural:**
  `configurationDisplayName`/`description` ya sabit literal ya hazır
  `String` alır; interpolasyon yok. App Intent kaldırıldı (gerekmedi; tanı
  sırasında şüpheliydi), 17 gösterge ayrı `StaticConfiguration`
  (`GaugeWidget<Spec>`, kind "ToqdasGauge.<rawValue>"; Batarya/12 V/Menzil
  W5 kind'larını korur). **Kurulum kuralı:** saat uygulaması asla
  `devicectl uninstall` ile silinmez — iPhone WCSession eşliği kopar
  (`installed=false`, "Watch app is not installed."). Güncelleme iPhone
  uygulamasına gömülü `Watch/ToqdasWatch.app` üzerine kurularak yapılır.

- **Yaklaş-aç Faz 2 · arka planda bağlanma (2026-12-11, 748 test):**
  Kod okumasıyla bulunan üç engel giderildi; **ön plan davranışı aynı**
  (4 sn bekçi, tarama fazları, politika gecikmeleri).
  (1) Arka planda doğrudan bağlanma bekçisiz **bekleyen bağlantı**
  (`BleBackgroundConnectPolicy`): iOS isteği askıda bekletir, araç menzile
  girince bağlanıp uygulamayı uyandırır (`gatt_pending_connect`); kopma
  sonrası arka planda gecikme 0 (askıda `Task.sleep` çalışmıyordu).
  Öne gelişte bekleyen istek hâlâ bağlanmadıysa 4 sn bekçi kurulur
  (`gatt_pending_foreground`). (2) `KnownPeripheralStore`: son araç UUID'si
  VIN başına kalıcı (`toqdas.ble.peripheral.v1.<VIN>`), uygulama yeniden
  açılınca `retrievePeripherals` ile taramasız bulunur (`gatt_retrieve`);
  arka planda filtresiz tarama sonuç vermez (`gatt_scan_background`).
  (3) Restore: `willRestoreState` radyo durumu bilinmeden gelir — eskiden
  `guard isRadioOn` ile atılıyordu; artık radyo açılınca işlenir ve
  BleConnection `connect(to:)` ile kendi kaydını kurar (didConnect `===`
  düşmesi giderildi). Restore komut göndermez (invariant korunur).
  `GarageModel` yaşam döngüsü `ble.isAppInBackground`'ı ayarlar.
  Araç başı doğrulama bekliyor (Faz 1 ile birlikte).

- **W6 · Saat ↔ iPhone anlık veri (2026-12-11, 754 test):** "Sürekli açık"
  kanal platformda yok; hedef veri değişince saniyeler içinde teslim.
  `WatchLiveSyncPolicy` (Core, saf): (1) saat uygulaması açıkken iPhone
  `isReachable` → snapshot ayrıca `sendMessage` ile canlı gider ve kısma
  30 → 5 sn; saat ekrandayken her 10 sn `requestLiveRefresh` (sessiz,
  kuyruksuz; saatten gelen mesaj arka plandaki iPhone uygulamasını
  uyandırır). (2) Kadranda komplikasyon varken önemli değişiklik
  (`complicationPushFingerprint`: kilit, kapı/bagaj, şarj, komut sonucu,
  12 V kritik) `transferCurrentComplicationUserInfo` ile; günlük kota
  5 yedekle korunur, ilk yayında harcanmaz. (3) iPhone'da saat yeniden
  erişilebilir olunca context + canlı mesaj hemen; saatin yenileme isteği
  kısmayı atlar (`publishWatchSnapshot(force:)` — eskiden değişmemiş veri
  yutulup saat "eski" sanıyordu). Açılışta tazelik eşiği 30 → 15 sn.
  Saat göstergesi: "Canlı · 3 sn" / "iPhone uygulaması uykuda · son veri
  2 dk". "snapshot alındı" tanısı dakikada bir (sayaçlı). Sınır: uygulama
  değiştiriciden kapatılmış iPhone uygulaması uyandırılamaz.

- **W6.1 · Arka plan uyanmasında model yoktu (2026-12-11):** İlk cihaz
  ölçümü "Canlı · 32 sn". Saat sayaç özeti (`canlı: istek/yanıt/hata/
  erişilemez/canlı veri`, dakikada bir) 3 dakikada 18 istek / **0 yanıt /
  0 hata** gösterdi. Kök neden: `GarageModel` `@StateObject` olarak
  tembel oluşuyordu; iOS uygulamayı ekransız uyandırınca SwiftUI arayüzü
  kurmaz → WCSession etkinleşmez, `CBCentralManager` restore kimliğiyle
  yaratılmaz (Faz 2 restore'u da etkiliyordu). Düzeltme:
  `GarageModel.shared`, `ToqdasApp.init`'te oluşturulur; App
  `@ObservedObject` kullanır. Sonrası: istek 6 / yanıt 6 / dakikada ~6
  canlı veri, kullanıcı ölçümü "Canlı · 10 sn". Ayrıca saatte komplikasyon
  zaman çizelgesi yalnız gösterilen değer değişince ya da 15 dk'da bir
  tazelenir (dakikada 28 yenileme bütçeyi yiyordu).

- **#1 Araç açık kaldı uyarısı (2026-12-11, 761 test):**
  `Core/LeftOpenPolicy` (saf, 7 test). BLE "hazır"dan koptuğu anda son
  imzalı durum ≤10 dk eski ve kapı/bagaj/kilit açıksa iOS'a 2 dk sonrası
  için time-sensitive bildirim kurulur (`toqdas.leftopen.v1`; iOS zamanlar,
  uygulama askıdayken de gelir); bağlantı geri gelince iptal
  (`left_open_scheduled/cancelled`). Bilinmeyen/eski durumda uyarı yok.
  Komut göndermez; dokunma uygulamayı açar, kilitleme onay kapısından.
  Ayar `toqdas.leftopen.enabled` (varsayılan açık); UI düğmesi hesap
  sekmesindeki commit'lenmemiş değişiklik netleşince bağlanacak.

- **#2 Lastik yavaş kaçak tespiti (2026-12-11, 769 test):**
  `Core/TireLeakDetector` (8 test). Bulut lastik ölçümleri gün × lastik
  başına en güncel değer olarak saklanır (`toqdas.tire.history.v1.<VIN>`,
  30 gün; eksik/0 psi yazılmaz). Kaçak = 7 günlük pencerede ≥3 gün veriyle
  ≥2,5 psi düşüş **ve** diğer lastiklerin ortalama düşüşünden ≥2 psi
  fazlası (soğuk havada dört lastik birlikte düşer → uyarı yok). Lastik
  başına günde bir bildirim (`NotificationDedupe`), tanı `tire_leak ·`.

- **#3 12 V akü erken uyarı (2026-12-11, 775 test):**
  `AuxiliaryBatteryTrend` genişletildi (6 test): 7 günlük bilinen günlere
  en küçük kareler eğimi (`dailySlope`, eksik gün 0 sayılmaz); ≥4 gün ve
  ≤ −0,5 puan/gün ise kritik eşiğe (%25) kalan gün (`daysToCritical`,
  ufuk 14 gün). Sağlık kartında "Bu hızla ~N günde kritik · tahmin"
  satırı; akü henüz %40 üstündeyken ≤7 gün kaldıysa günde bir bildirim
  (`toqdas.aux.forecast.notified.<VIN>`, tanı `aux_forecast ·`). Uyarı
  bandına inince mevcut 12 V uyarısı devralır.

- **#4 Aracım nerede (2026-12-11, 778 test):** `Core/VehicleLocation`
  (3 test): yalnız sunucu koordinatı; nil/sonlu değil/aralık dışı/tam 0,0
  reddedilir (uydurma nokta yok), yaş metni, 24 sa üstü "eski olabilir".
  `App/Dashboard/VehicleLocationCard`: iOS 16 uyumlu `Map` + iğne,
  "Haritalar'da yürüyerek git" (`MKLaunchOptionsDirectionsModeWalking`).
  Geocoding yok; widget/komplikasyon/saate konum yazılmaz. Araç sekmesi
  kontroller listesinde "son görülme" kartının ardında.

- **#5 Soğuk sabah önerisi + Uyarı ayarları (2026-12-11, 782 test):**
  `Core/ColdMorningPolicy` (4 test). iOS zamanlanmış bildirimi önceden
  kurar; bu yüzden her taze bulut verisinde son bilinen dış sıcaklık
  ≤3 °C (≤12 sa eski) ise sıradaki kalkış − 15 dk'ya bildirim
  (`toqdas.coldmorning.v1`) kurulur, değilse kaldırılır. Metin "son
  bilinen" der; klima kendiliğinden açılmaz (dokunma uygulamayı açar).
  Yeni `NotificationSettingsView` (Hesap merkezi → "Uyarı ayarları"):
  #1 açık kaldı uyarısı düğmesi (`toqdas.leftopen.enabled`) ve soğuk sabah
  açma + kalkış saati (`toqdas.coldmorning.enabled/departureMinutes`,
  varsayılan kapalı / 08:00).

- **#6 Sürüş günlüğü ve tüketim (2026-12-11, 789 test):** `Core/DrivingLog`
  (7 test). Ardışık bulut örnekleri (km, batarya %) arasında km artıp
  batarya düştüyse sürüş aralığı (km + yüzde düşüşü); batarya arttıysa
  km sayılır, tüketime girmez. Geri giden kilometre, >1.500 km sıçrama ve
  zamanda geriye giden örnek yok sayılır; örnek zamanı aracın güncelleme
  zamanı (aynı bulut verisi iki kez sayılmaz). Günlük km, %/100 km
  (≥10 şarjsız km), ortalama dış sıcaklık; 30 gün
  (`toqdas.drivinglog.v1.<VIN>`). Enerji sekmesinde `DrivingLogCard`
  (bugün/dün/7 gün, "tahmini", kWh yok).

- **#7 Akıllı Yığın önemi (2026-12-11, 792 test):** `ComplicationRelevance`
  (3 test): taze veride kapı/bagaj açık 100 (30 dk), şarj 80 (1 sa), 12 V
  kritik 60 (1 sa), araca bağlı 50 (10 dk); eski/bilinmeyen 0. Saat
  widget kayıtları `TimelineEntryRelevance` taşır; Smart Stack Toqdas'ı
  bu anlarda öne getirir.

- **#8 Ultra Eylem Düğmesi / Kısayol (2026-12-11, 796 test):**
  `Watch/WatchStatusIntent.swift`: salt okunur `ToqdasStatusIntent` +
  `ToqdasWatchShortcuts` ("Toqdas durumu"). Saatin son bilinen
  snapshot'ından `ComplicationPresentation.spokenStatus` (4 test) cümlesi:
  kilit (eski veride "son bilinen"), açık kapı/bagaj, batarya, menzil,
  12 V, veri yaşı; eksik değer söylenmez, VIN yok. Komut göndermez.
  `ComplicationPresentation.swift` saat uygulaması hedefine de eklendi.
  Kurulum: Ayarlar › Eylem Düğmesi › Kısayol › "Toqdas durumu".

- **#9 Yaklaşma ön bildirimi (2026-12-11, 797 test):**
  `ApproachUnlockNotice` (Core, 1 test): saat, iPhone'un komut kaydı
  "Otomatik kilit açma (yakınlık) · doğrulama yok" olduğunda (≤60 sn taze,
  aynı kayıt bir kez) hafif titreşim + "Kilit açılıyor…" bildirimi verir.
  `WatchLink.accept` içinde (yalnız watchOS): komplikasyon kanalıyla arka
  planda da çalışır; "Komut sesi" ayarına uyar. Doğrulama sonrası mevcut
  kilit açılma sesi devam eder. Komut göndermez.

- **#10 Şarj canlı etkinliği (2026-12-11, 801 test):**
  `Core/ChargingActivityState` (4 test): yüzde, hedef, ölçülmüş hızla
  tahmini bitiş (hız >%0,02/dk yoksa "—"), 15 dk eskime, başlat/güncelle/
  bitir kararı. `Shared/ChargingActivityAttributes` (uygulama + widget),
  `Widget/ChargingLiveActivity` (kilit ekranı + Dynamic Island; son
  güncelleme saati ve eski veri turuncu). `GarageModel` her şarj
  güncellemesinde kartı yönetir; `NSSupportsLiveActivities` eklendi.
  Sınır: APNs yok → kart yalnız uygulama uyandığında güncellenir.

- **#11 StandBy (2026-12-11):** iPhone widget'ı `showsWidgetContainerBackground`
  false iken (StandBy) küçük boyda büyük değerli ayrı yerleşim kullanır:
  araç adı, kilit (yazıyla), büyük batarya %, menzil, son erişim. Komut
  düğmesi yok. Widget'taki `toqdas://command?action=…` düğmeleri ve Siri
  kısayolları artık onay kapısından geçer (aşağıda).

- **Onay kapısı: widget/Siri bağlantıları (2026-12-11):** `onOpenURL`
  komutu doğrudan göndermiyordu kuralına aykırıydı (widget/Siri onaysız
  kilit/aç). Artık `GarageModel.pendingShortcutCommand` → onay penceresi
  ("Kilitle? · Gönder/Vazgeç"); komut yalnız "Gönder" ile
  `handleShortcutCommand`'a gider. Widget salt okunur kalır.

- **Hesap sekmesi sadeleştirme (2026-12-11):** Daha önce commit'lenmemiş
  bırakılan değişiklik (hesap sekmesinden saat eşitleme, park hatırlatıcısı
  ve cihaz tanı kartlarının kaldırılması) kabul edildi; kartlar kaybolmadı:
  park hatırlatıcısı → "Uyarı ayarları", saat eşitleme + son 10 tanı olayı
  → yeni `DiagnosticsView` (Hesap merkezi → "Tanı"). Eski kart kodu silindi.

- **Tanı kaydı hacmi (2026-12-11, 806 test):** Cihaz kanıtı: 500 satırlık
  kayıt evde yalnız 14 dk'yı kapsıyordu (−87…−97 dBm zıplamasıyla "Bağlı
  RSSI" 14 dk'da 119 satır; her 60 sn'lik araç oturumu ~35 satır) → araç
  başı denemesinin kanıtı 15 dk'da silinirdi. Değişiklikler: RSSI satırı
  ≥10 dB / 60 sn; sürüş modu yalnız değişince
  (`recordDiagnosticIfChanged`); kapasite 2000; kalıcı yazım her olayda
  değil en fazla 3 sn'de bir toplu, arka plana geçişte hemen
  (`flushDiagnostics`). 3 test.
- **Yakınlık kontrolü (2026-12-11, cihaz kaydı):** Faz 2 bekleyen bağlantı
  arka planda çalışıyor (her araç oturum kapanışından ~1 sn sonra), anahtar
  sağlıklı ("sunucu araç anahtarı var"), kopmalar uzak kanıtı sayılıyor.
  Yeni kodla yaklaş-aç/uzaklaş-kilitle henüz denenmedi. Açık konu: evde
  ~−90 dBm'de dakikada bir tam bağlantı döngüsü (pil ölçümü bekleniyor).

- **Klima: araçtaki sıcaklık ≠ seçili hedef (2026-12-11, 810 test):**
  Kullanıcı: Trumore'dan 24 °C ile açtı, Toqdas 27 °C gösterdi. Kök neden:
  kayıtlı tercih varken araç değeri yok sayılıyor, not "hedef 27" diyordu.
  `ClimateTemperatureDisplay` (Core, 4 test) + `ClimateViewModel.reportedTemperature`:
  kartta "Araçta 24,0°C" (doğrulanmış okuma), büyük sayı "Seçili hedef";
  farklıysa uyarı; not "araçta X · seçili hedef Y (uygulanmadı)". Tercih
  araç değeriyle ezilmez. Her okumada `climate_status · araçta=… seçili=…`
  tanısı (eski "24 → 30" gözlemi araç alanının güvenilirliğini sorgulatıyor;
  kanıt toplanıyor). **Kanıt geldi:** klima açıkken araç 24,0 (Trumore ile
  aynı), kapandıktan sonra 30,0 bildiriyor → kapalıyken değer kullanılmaz.

- **Uzaklaşma kanıtı kalıcı (2026-12-11):** Cihaz kaydı 18:23: uygulama
  yeniden başlayınca (güncelleme kurulumu) bellekteki "kopma uzakta oldu"
  kanıtı silindi; uzun kopma sıfırlaması uzak taban istedi, kullanıcı
  −37…−74 dBm'de yakındayken `proximity_near_ignored` ile açma yapılmadı,
  kilit elle açıldı. Aynı şey iOS uygulamayı bellekten atınca da olurdu.
  `farEvidenceFromLinkLoss` artık zaman damgasıyla kalıcı
  (`toqdas.proximity.farEvidenceAt.<VIN>`, 12 sa geçerli); tek bilet
  kuralı aynı (yaklaşmada tüketilir, güçlü sinyalde kopma kanıt sayılmaz).

- **#12 Kısayollar otomasyonları (2026-12-11, 803 test):** üç salt okunur
  App Intent + AppShortcut (toplam 10, Apple sınırı): "Araç güvende mi"
  (`VehicleSecurityAnswer`, 2 test; `ReturnsValue<Bool>`; taze BLE
  verisinde kapılar dahil, yoksa diskteki son bilinen kilit/bagaj ≤24 sa;
  bilinmiyorsa değer false, cümle "bilinmiyor"), "12 V akü durumu" (bulut
  yüzdesi + eğilim + tahmin), "Lastik durumu" (bugünkü en düşük + kaçak
  şüphesi). Komut göndermez.


- Sıfırdan rewrite yok; strangler pattern benzeri kademeli geçiş.
- Bir seferde tek sınır: önce BLE, sonra DI, sonra UI.
- Davranış değişikliği ile refactor aynı PR'da karıştırılmaz.
- Güvenlik kapıları UI'da değil, domain/servis katmanında kalır.
- Anahtar, token ve VIN gibi hassas veriler loglanmaz.

- **Restore sonrası bağlantı boşluğu (2026-12-11, 811 test):** Cihaz kaydı:
  18:13:59'dan sonra uygulama arka planda iOS tarafından kapatıldı (çökme
  kaydı yok), 18:15:17'de restore ile döndü. Geri alınan araç `connecting`
  durumundaydı; kural yalnız `disconnected` kabul ettiğinden taramaya
  düşüldü, arka planda tarama sonuçsuz → 18:15–18:22 bağlantı yok
  (uzaklaşma/açık kaldı uyarısı da bu yüzden çalışamadı).
  `BleBackgroundConnectPolicy.canReuse`: `connecting`/`connected` sahiplenilir
  (`gatt_adopt` tanısı), yalnız `disconnecting` beklenir. Yanıltıcı
  "kayıtlı araç kimliği yok" metni ayrıştırıldı.

- **Kayıt kökenli iyileştirmeler (2026-12-11, 816 test):**
  #2 komut kaynağı: `BleConnection.nextCommandSource` (pano/komut ekranı/
  saat/kısayol/yakınlık/yakınlık-bilet/geofence) → `nonce_packet_prepared
  … · kaynak=…`; reddedilen komutun etiketi sonrakine sızmaz.
  #3 `LockFlickerFilter`: güç durumu bilinmeyen tek paketteki kilit değişimi
  bir okuma bekletilir (`lock_flicker_held`); tekrar ya da bilinen güç
  durumu kabul; bekleyen komut varken süzme yok.
  #1 "Açık kaldı" bildirimine Kilitle düğmesi: komut göndermez, uygulamayı
  açıp mevcut onay kapısını gösterir (`left_open_lock_tapped`).
  #6 `ConnectionCostLedger` (saatlik kova, 48 sa): Tanı ekranında "son 24
  saat N bağlantı (arka planda M)"; evde duraklatma kararı buna dayanır.
  #4 `ProximityScorecard` (7 gün, 200 olay): her yaklaşmanın sonucu
  (açma/zaten açık/önce uzaklaşma yok/eski durum/güç/çift/kural/başlatılamadı)
  + "ilk yakın örnek → açma" süresi; Tanı ekranında karne. Eski
  `proximity_latency … none ms` yerine süre yazılır.
  #7 "Klima açıldı" bildirimi araçta çalışan sıcaklığı yazar (seçili hedef
  değil); `noteReported` artık `applyVerified`'dan önce.
  #5 (evde duraklat) ertelendi: araç evde park ederken asıl kullanımı
  bozar; #6 ölçümü birkaç gün toplandıktan sonra karar. #8 (şarj hedefi
  bildirimi) ve #9 (saatte son komut) zaten mevcut.

- **Şarj enerji/ücret tahmini (2026-12-11, 822 test):** Araç kWh/kW
  göndermez. `ChargingCostEstimate` (Core, 4 test): eklenen enerji =
  yüzde farkı × kapasite; ücret × kullanıcı fiyatı × kayıp (AC 1,10 /
  DC 1,05, >22 kW DC); hedefe kalan kWh/₺; güç ≈ %/dk × kapasite × 60;
  eklenen menzil = araç menzil farkı (oturum başı menzil
  `toqdas.charging.startRange.<VIN>`). Tahminler "≈"; fiyat girilmediyse
  ücret "—". Canlı etkinlik (kilit ekranı + Dynamic Island) ve orta boy
  widget hazır metin gösterir (VIN yok, komut yok). Şarj yokken widget
  aylık satırı: Togg kaydı (`ChargingSpendStore`) varsa o, yoksa geçmişten
  "≈" tahmin.
  **Astor tarifesi (823 test):** AC/DC ayrı fiyat (`toqdas.chargePriceDCPerKWh`;
  0 ise DC'de AC fiyatı). `ChargingTariff.astor` AC 9,89 / DC 13,99 ₺
  (Eyl–Eki 2026 kamu listeleri; resmi siteye erişilemedi) — Şarj
  hesaplayıcısında "Astor tarifesini uygula" düğmesi; tarih metinde.

- **Park koruması / 12 V (2026-12-12, 825 test):** Kullanıcı 12 V'ta %31
  düşüş ve çalışmayan araç bildirdi. Kayıt: 12.12 00:00–08:00 telefon evde
  (−93 dBm) saatte ~60 tam BLE oturumu kurdu (Faz 2 `reconnectDelay`
  arka planda zayıf-sinyal seyreltmesini de 0'a çekiyordu) → araç anahtar
  modülü gece boyunca uyanık. Kesin pay ölçülemedi (araç 12 V tüketimi
  görünmüyor) ama güçlü aday. `BleBackgroundConnectPolicy.parkPause`:
  arka planda ≤−85 dBm'de üst üste 2 kopmadan sonra bekleyen bağlantı
  KURULMAZ, 15 → 30 dk beklenir (`park_guard`); ön plan (`park_guard_reset`)
  ya da güçlü sinyal sıfırlar. Bedel: evden araca yürürken uygulama
  açılmazsa yaklaş-aç gecikebilir. Ölçüm: Tanı → Bağlantı maliyeti.

- **12 V geçmişi siliniyordu (2026-12-12, 826 test):** Pano bellekte boş
  geçmişle başlayıp ilk ölçümü ona ekleyip kayda yazıyordu → her açılışta
  önceki günler gidiyordu (kayıtta yalnız bugünkü %96 vardı; %31 düşüş
  yoktu). `AuxiliaryBatteryHistoryStore.record(percent:on:key:)` diskteki
  kayda ekler; `GarageModel.noteCloudTelemetry` arka planda da yazar.

- **Arka planda bulut sorgusu yok (2026-12-12, 833 test):** Kayıt: pano
  döngüleri arka planda da (BLE uyanmalarıyla) araç durumunu 30 sn'de,
  klima durumunu ~95 sn'de sorguluyordu. Sunucunun araca iletip iletmediği
  bilinmiyor; 12 V riski. `CloudPollPolicy`: yalnız ön planda; klima
  kapalıyken 5 dk, açık/işlemdeyken 60 sn; ön plana dönüşte hemen.
  Aynı kayıtta 12.12 08:10'da 5 "Kilidi aç" ACK aldı ama kilit değişmedi
  (12 V boş → aktüatör çalışmadı); gece 11→12 saatte ~60 BLE oturumu vardı.
- **Kilit efekti (2026-12-12, 833 test):** `Core/LockEffect` (saf zamanlama) +
  `App/Dashboard/LockEffectCard` (panoda hızlı eylemlerin altında). Yalnız
  "…araç durumuyla doğrulandı" metninde oynar (ACK'de değil). Kilitle: dörtlü
  2 kez, aynalar katlanır, tek korna dalgası + titreşim; Aç: dörtlü 1 kez,
  aynalar açılır, korna yok. Hareketi azalt: sabit dörtlü, hareketsiz.
  Korna sesi ayarı `toqdas.lockEffect.hornSound` (varsayılan kapalı; açıkken
  doğrulama çift bipinin yerini alır). "Önizle" araca komut göndermez.
  Temsilîdir; araçtaki gerçek dörtlü/ayna/korna ölçülmez (kartta not).
- **Fotoğrafta kilit efekti (2026-12-12, 837 test):** `Core/LockEffectMarkers`
  (normalize far/ayna noktaları, fill/fit dönüşümü, görsel boyutu parmak izi →
  yeni fotoğrafta eski noktalar yok sayılır; `toqdas.lockEffect.markers.<kaynak>.<vin>`).
  `App/Dashboard/LockEffectTrigger` tek tetikleyici (titreşim/korna bir kez);
  `PhotoLockEffectOverlay` araç görünümü kartında: işaret yoksa kenar/köşe
  parıltısı, varsa farlarda parıltı + aynalarda katlanma oku.
  `LockEffectMarkingSheet` Kilit efekti → Önizle menüsünden açılır.
- **Video kilit efekti (2026-12-12, 840 test):** `Core/LockEffectVideo`
  (≤15 sn, ≤150 MB; Application Support/LockEffectVideos, VIN+tür başına).
  Kullanıcı kendi ürettiği (ör. yapay zekâyla canlandırılmış fotoğraf)
  kilitleme/açma videosunu Kilit efekti → "Önizle · ayarla" menüsünden
  içe aktarır; doğrulanan değişiklikte `LockEffectVideoOverlay` araç
  görünümünde bir kez sessiz oynar, video varsa parıltı katmanı çizilmez.
  Uygulama hiçbir yapay zekâ servisine bağlanmaz; video cihazdan çıkmaz.
- **Efekt videoları ekranı (2026-12-12, 841 test):** `LockEffectVideosSheet`
  iki videoyu sessiz döngüde gösterir; içe aktarmadan hemen sonra açılır
  (yanlış seçim görülsün). "Yer değiştir" (`LockEffectVideo.swap`) ve aynı
  video uyarısı (`identical`). Giriş: kartta "Video efekti açık · videoları gör".
- **Kilit efekti tetiği yeniden (2026-12-12, 846 test):** Analiz: (1) hızlı
  doğrulama metni yön içermediğinden en sık yolda efekt oynamıyordu; (2) kart
  anahtar/aracın kendi kilitlemesi efekt üretmiyordu; (3) gecikmeli yolda
  "zaten kilitliydi" durumunda efekt oynuyordu; (4) arka planda/başka sekmede
  efekt kayboluyordu. Artık `LockEffectDecider` imzalı telemetrideki GERÇEK
  kilit geçişini izler (ilk okuma, aynı durum, 120 sn'den eski önceki okuma ve
  sıra dışı okuma efekt üretmez). Görülemeyen anda olan geçiş
  `LockEffectPending` ile 120 sn bekletilir; Araç sekmesi görünür ve uygulama
  aktif olunca bir kez oynar ("· 25 sn önce"). Titreşim/korna yalnız oynarken.
- **Araç görünümü düzeni (2026-12-12):** kart tam genişlik (araç ~2 kat);
  Batarya/12 V büyük halkaları üst karttaki değerlerin tekrarıydı → kartın
  altında küçük `MiniGauge` satırı. "Fotoğraf ekle" başlıkta 44 pt ikon.
  Cihazda ekran görüntüsüyle doğrulandı (kilit efekti videosu tam genişlikte).
- **Efekt renkleri (2026-12-12, 847 test, kullanıcı tercihi):** kilitleme
  KIRMIZI, açma YEŞİL (`LockEffect.tint`); ışıklar, kenar parıltısı, korna
  halkası, son ikon ve Kilit efekti kartı durum metni. Videolar yeniden üretildi.
  Uygulamanın diğer kilit rozetleri (ör. "KİLİTLİ" yeşil) değişmedi.
- **Araç altı aydınlatma (2026-12-12, 848 test):** `LockEffect.underglow`
  (kilitleme: dörtlüyle nabız → söner; açma: yumuşak yanar, 1,2 sn kalır →
  söner). Çizim kartında gövde çevresi, fotoğraf katmanında alt bant, videoda
  aracın arkasında zemin elipsi; renk efekt rengi (kırmızı/yeşil).
- **Sinyal rengi sabit (2026-12-12):** far/stop/ayna sinyali (dörtlü) her iki
  yönde turuncu (`LockEffect.signalTint`); kırmızı/yeşil yalnız araç altı
  ışık, korna halkası, son ikon ve durum metninde. Açma karşılama farı beyaz.
- **Ayna yakın çekimi + video betikleri (2026-12-12):** videoda efekt
  sırasında sol üstte ayna büyüteci ("Ayna katlanıyor/açılıyor"); kartta ayna
  hareketi küçük kaldığı için. Üretim betikleri `Scripts/lock-effect-video/`.
  Cihaz testi: kilit 5/5, açma 3/4 denemede oynadı (ilk açma denemesi test
  açılışıyla çakıştı).
- **Farlar (2026-12-12, 849 test):** `LockEffect.headlights` — açmada
  dörtlüden sonra farlar yanar ve efekt sonuna kadar açık kalır; kilitlemede
  açık farlar kilit ikonuyla birlikte söner. Çizim kartında beyaz koni +
  lambalar; videoda far ışıması + yere düşen hüzme, kapalıyken far camı
  karartılır. Gösterimdir; araçtaki farları yakmaz/söndürmez.
  Düzeltme: geç kurulan video katmanı etkin isteği `onAppear`'da başlatır.
- **Bagaj efekti (2026-12-12, 851 test):** `LockEffect.Kind` +trunkOpen/trunkClose
  (`isTrunk`, `trunkPosition`, `affectsMirrors=false`). İmzalı telemetride
  `trunkAjar` 0↔1 geçişi `LockEffectDecider.observeTrunk` ile; aynı bekletme
  kuralı. Mavi alt ışık, tek turuncu sinyal, korna yok, hafif titreşim; son ikon
  yukarı/aşağı ok. Çizim kartında üstten kapak; videoda sağ üstte bagaj yakın
  çekimi ("Bagaj açılıyor/kapanıyor"). Video dosyaları
  `lock-effect-trunk-open|close-<VIN>.mov`; menüde önizleme + video seçimi.
- **Bagaj görseli yeniden + foto düğmesi (2026-12-12):** bagaj videosunda
  çizgi film büyüteç yerine sol üstte arka görünüm paneli (aracın üstüne
  binmez): "BAGAJ · Açılıyor…/Açık", ilerleme çubuğu, T10X tam genişlik stop
  çubuğu, kapak üst menteşede döner, bagaj içi şerit ışık, mavi zemin ışığı.
  Araç görünümü kartından fotoğraf ekleme düğmesi kaldırıldı (kullanıcı isteği);
  mevcut fotoğraf varsa "Kaldır" kalır.
- **Ayarlar ekranı + Araç sekmesi sırası (2026-12-13, 852 test):** dişli artık
  menü değil, `settingsRoot`'u (NavigationStack'e itilen sayfa; sheet değil →
  kartların kendi onay/sayfa sunumları çalışır) açar. `SettingsPage`: Araç (renk
  seçimi `VehicleAppearanceStore.saveOverride`, batarya kapasitesi, klima hedefi,
  şarj hedefi), Dijital anahtar ve otomasyon (bleCard, proximityCard,
  geofenceCard, BT komut/tarama), Kilit ve bagaj efektleri, Şarj ücreti
  (chargingCalculator), Bildirimler, Görünüm (tema/yoğunluk), Yardım ve kayıtlar
  (rehber, araç detayı, servis, seyahatname, hesap merkezi, tanı); araç seçimi
  (birden çok araç) ve çıkış kökte. Araç sekmesi: Durum → Araç görünümü → Hızlı
  kontroller → Şimdi önemli → Klima → Son komut → Tüm kontroller (cam, kısa
  "Yakınlık ve geofence" satırı → Ayarlar, son görülme, konum, Bluetooth).
  Kilit efekti görünürlük kaydı Araç görünümü kartına taşındı. Rehber/ilk açılış
  metinleri güncellendi. DEBUG: `-openSettings <sayfa>`.
- **Ayarlar çökmesi düzeltmesi (2026-12-13):** "Tüm kontroller" açılınca uygulama çöküyordu. Kök neden
  (`.ips` raporu, "Thread stack size exceeded"): Yakınlık satırı `NavigationLink { settingsPage(.automation) }`
  ile tüm Otomasyon sayfasını hemen kuruyordu. Düzeltme: sayfalar değer ile itiliyor
  (`NavigationLink(value:)` + kökte `navigationDestination(for: SettingsPage.self)`), böylece sayfa yalnız
  istenince kurulur. Cihazda Ayarlar sayfaları (automation, help, vehicle) çökmeden açıldı; yeni çökme raporu yok.

- **Günlük özet (2026-12-13, 857 test):** `Core/DailySummaryInput` (saf): yalnız bugünkü
  tanı olayları, VIN/uzun token/seId-no temizliği, en fazla 60 satır ve 4000 karakter,
  Türkçe talimat. `App/Dashboard/DailySummaryCard` (`@available(iOS 26)`,
  `FoundationModels`): Araç sekmesinde "Şimdi önemli" altında; özet cihaz üstünde
  üretilir, dışarı gönderilmez; model yoksa kart yer kaplamaz. iOS 16 hedefinde
  uygulama kodu derlenir; `Widget/ChargingLiveActivity.swift` hatası ayrıca var (bu
  işten önce).
- **Siri günlük özet niyeti (2026-12-13, 860 test):** `App/DailySummaryIntent` (AppIntent,
  salt okunur, komut yok, uygulamayı açmaz) — `DailySummaryDialog` (Core, saf yanıt metni:
  olay yok / model yok / kısaltılmış özet) + `DailySummaryModel` (`@available(iOS 26)`,
  Foundation Models). Kısayol ifadesi eklenmedi: uygulamanın App Shortcut sınırı (10) dolu;
  niyet Kısayollar uygulamasında görünür. `NotificationPosterTests` Swift 6 eşzamanlılık
  hatası için sayaç kutusuna çevrildi (önceden derleme engelleniyordu).
- **12 V değer ve zaman tutarlılığı (2026-12-13, 861 test):** Ekrandaki 12 V değeri eskiden canlı
  telemetriden, zaman etiketi başka bir zaman damgasından geliyordu (75 ve "1 saat önce" birlikte
  görünüyordu). Artık tüm 12 V okumaları (halka, renk, öncelik, bakım, uyarılar) en son geçmiş
  ölçümünden (`AuxiliaryBatteryHistory.latest`, değer+zaman aynı kayıt) gelir; kayıt yoksa canlı
  telemetri. Halkanın altında ölçüm saati gösterilir. Test cihazının `TESTVIN…` sahte geçmiş
  kaydı gerçek aracı etkilemez.
- **Klima gösterimi (2026-12-13):** klima açık ve araçtan geçerli değer geldiğinde büyük sayı
  aracın bildirdiği sıcaklık (ör. Trumore'dan 25 derece ayarlandıysa 25,0°C, "Araçta"); seçili hedef
  altta "Seçili hedef 27,0°C" (farklıysa uyarı). Klima kapalıyken büyük sayı seçili hedef kalır;
  araç değeri yalnız açıkken geçerlidir (kapalıyken bildirilen değer eski olabilir).

- **Toqq asistan (2026-12-14 – 2026-12-17, 960 test):** Toqdas içinde "Asistan" sekmesi.
  Yönlendirici (`Core/AssistantRouter`) ve 68 cümlelik Türkçe ölçüm seti (%98); şarj planı,
  tarife, haftalık özet ve detaylı durum (Foundation Models anlatımı, sayı doğrulama kapısıyla).
  Komutlar yalnız onay kapısından geçer; model yedeği yalnız salt okunur durum konusu önerir.
  Takip soruları için bağlam (`AssistantContext`). "Merhaba Toggy" uyandırma (varsayılan açık,
  yalnız ön planda) ve dikte; ikisi ortak `AudioCapture` servisine abone olur. Konuşma bitince
  kayıt sessizlikte kapanır (`VoiceEndpoint`). Siri "Toqdas'a sor" niyeti uygulama kapalıyken
  son kaydedilmiş veriyle yanıtlar.
- **Yakınlıkla kapı kilidi (aynı dönem):** Kilit açma yalnızca ön planda ve Face ID /
  cihaz doğrulamasıyla; arka planda bildirim ve 60 sn'lik bekleyen açma. Geçici duraklatma
  (1 sa / 8 sa, bellekte). Olay geçmişi (`ProximityEventLog`). Ev bölgesi kısıtı ve konuma göre
  kalibrasyon. Doğrulanan kilit açma/kapama için başarı bildirimi. Kapı kuralları testlerle sabit.
- **Açık doğrulamalar:** Toggy yanıt gecikmesi, uyandırma ve yakınlık maddeleri telefonda henüz
  tam denenmedi.
