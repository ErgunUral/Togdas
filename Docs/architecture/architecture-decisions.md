# Toqdas iOS — Architecture Decisions (ADR)

**Proje:** ToqdasIOS  
**Tarih:** 22.11.2026  
**Biçim:** Hafif ADR (Durum, Bağlam, Karar, Gerekçe, Sonuç, İzleme)

---

## ADR-001: Native Swift/SwiftUI

**Durum:** Kabul edildi (devam)  
**Bağlam:** BLE dijital anahtar, Watch/Widget, Siri, Keychain/SecKey, yakınlık otomasyonu platforma özgü.  
**Karar:** iOS için native Swift/SwiftUI; Android ayrı native Kotlin.  
**Gerekçe:** CoreBluetooth, WidgetKit, WatchConnectivity, AppIntents, background davranışları native'de güvenilir.  
**Sonuç:** İki kod tabanı; policy/parite manuel senkron.  
**İzleme:** Paylaşılan policy davranışlarını testlerle sabitle; parite dokümanını güncel tut.

---

## ADR-002: Core SPM modülü (`ToqdasCore`)

**Durum:** Kabul edildi (devam)  
**Bağlam:** UI'dan bağımsız iş kuralı/BLE/protokol testleri CI'da hızlı koşmalı.  
**Karar:** `Core/` SPM target; `Tests/` SPM test target.  
**Gerekçe:** `swift test` hızlı geri bildirim; bağımlılık yönü App→Core.  
**Sonuç:** 654 birim test. Core App'a bağımlı değil.  
**İzleme:** App'a özgü tipler Core'a sızmamalı; yeni policy'ler Core'da testle eklenmeli.

---

## ADR-003: Policy / Guard / Gate deseni

**Durum:** Kabul edildi (devam)  
**Bağlam:** Komut kapısı, yakınlık, reconnect, voice gibi kararlar güvenlik kritik.  
**Karar:** Kararları saf değer tiplerinde (`struct/enum`) tut; `now: Date` enjekte et.  
**Gerekçe:** Deterministik test, düşük yan etki, UI bağımsızlığı.  
**Sonuç:** `BLECommandPolicy`, `ProximityGate`, `ProximityCycleGuard`, `LockAckNarration` vb.  
**İzleme:** Yeni iş kuralı View içine gömülmeyecek; önce policy + test.

---

## ADR-004: Komut kapısı — READY + taze imzalı telemetri

**Durum:** Kabul edildi (kritik invariant)  
**Bağlam:** Araç komutları fiziksel etki üretir; stale/bağlantısız durumda yanlış güven riski var.  
**Karar:** Komutlar `BLECommandPolicy` kapısından geçer: link READY, imzalı telemetri mevcut, telemetri 15 sn taze, kilit için `isLocked != nil`.  
**Gerekçe:** ACK fiziksel sonucu kanıtlamaz; telemetri doğrulama kaynağıdır.  
**Sonuç:** UI "hazır" yalnız bu koşullarda; komut sonrası cooldown/verify akışları.  
**İzleme:** Kapı bypass eden yeni komut yolu eklenmeyecek; UI testleri pasif buton durumunu koruyacak.

---

## ADR-005: Yakınlık otomasyonu güvenlik modeli

**Durum:** Kabul edildi (devam)  
**Bağlam:** RSSI gürültülü; yanlış otomatik kilit/açma güvenlik ve kullanıcı güveni riski.  
**Karar:** Eşik marjı ±7 dB; uzaklaşmada ardışık örnek + dwell (profil bazlı); tek bilet yaklaşım; 30 sn belirsizlik guard; reverify/cooldown; açma sonrası kapı açılırsa grace sonlanır.  
**Gerekçe:** Android .57 paritesi, flap engelleme, yanlış unlock tekrarını azaltma.  
**Sonuç:** `ProximityGate`, `ProximityCycleGuard`, `AutoUnlockReverifyPolicy`, cooldown mantığı.  
**İzleme:** Saha doğrulaması araç başında yapılmalı; loglarda `auto_unlock_reverify`, `proximity_lock_skipped · auto unlock grace` izlenmeli.

---

## ADR-006: ACK ≠ fiziksel sonuç (dürüstlük kuralı)

**Durum:** Kabul edildi (kritik invariant)  
**Bağlam:** Araç ACK dönebilir ama kapı açık/servis modu/zayıf sinyal nedeniyle fiziksel etki olmayabilir.  
**Karar:** UI/metinlerde "başarılı" yazılmaz; "Doğrulandı" (telemetri), "Doğrulanamadı" (ACK var, telemetri yok), "Doğrulama yok" (ACK yok) kullanılır.  
**Gerekçe:** Yanlış başarı mesajı güvenlik riski.  
**Sonuç:** `LockAckNarration`, `VehicleCommandStatus.verified: Bool?`, Widget/Watch senkronu.  
**İzleme:** Yeni komut yüzeyleri aynı sözlüğü kullanmalı.

---

## ADR-007: DashboardView bölünmesi — extension-first, ViewModel-next

**Durum:** Kısmen uygulandı  
**Bağlam:** `DashboardView.swift` 4101 satırdı; bakım ve merge riski yüksekti.  
**Karar:** Önce dosyayı sorumluluk extension'larına böl (mevcut davranışı koru), sonra ViewModel çıkar.  
**Gerekçe:** Büyük davranış değişikliğini tek adımda yapmak regresyon riski yaratır; extension bölmesi derleme güvenli ara adımdır.  
**Sonuç:** `DashboardView.swift` 246 satır; 10 extension dosyası. `ProximityViewModel` iskeleti var, tam entegrasyon bekliyor.  
**İzleme:** Bir sonraki adım ProximityViewModel tam entegrasyonu, ardından Climate/Dashboard ViewModel.

---

## ADR-008: ToggAPI'nin Core/Networking'e taşınması

**Durum:** Kısmen uygulandı  
**Bağlam:** API client App katmanındaydı; test/mocking ve modül sınırı zayıftı.  
**Karar:** `ToggAPI` ve `SessionStore` `Core/Networking/` altına taşındı; endpoint bölünmesi ve protocol yüzeyi sonraki adım.  
**Gerekçe:** Networking altyapısı Core'da olmalı; App UI orkestrasyonuna odaklanmalı.  
**Sonuç:** `Core/Networking/ToggAPI.swift` (1034 satır) mevcut; hâlâ monolitik.  
**İzleme:** `APIClient` protokolü tam uyum, endpoint grupları, mock tabanlı entegrasyon testleri.

---

## ADR-009: Swift 6 geçişi — aşamalı, önce strict 5.9

**Durum:** Devam ediyor  
**Bağlam:** Swift 6 tam modu Sendable/izolasyon hatalarını yüzeye çıkarıyor.  
**Karar:** Ara aşama: Swift 5.9 + strict concurrency denetimleri; hedef aşama: `SWIFT_VERSION=6.0` / tools 6.x.  
**Gerekçe:** Bir seferde tüm Sendable hatalarını düzeltmek riskli; davranış koruyarak ilerlemek gerekir.  
**Sonuç:** VoiceSession Sendable hazırlığı yapıldı; WatchLink/BleConnection/GarageModel/ToggAPI tarafında ek iş bekleniyor.  
**İzleme:** `@unchecked Sendable` kullanımı gerekçeli ve dar kapsamlı olmalı; kalıcı çözüm actor/izolasyon.

---

## ADR-010: Watch/Widget salt-okunur komut modeli

**Durum:** Kabul edildi  
**Bağlam:** Widget extension ve Watch yüzeyi BLE/anahtar materyaline doğrudan erişmemeli.  
**Karar:** Widget veri gösterir; komut niyeti App/AppIntent/WatchLink üzerinden iPhone akışına gider; token/sertifika/özel anahtar WatchConnectivity payload'ına konmaz.  
**Gerekçe:** Güvenlik, yetki sınırı, Apple extension kısıtları.  
**Sonuç:** `VehicleWidgetSnapshot` VIN'siz complication kopyası üretebilir; WatchLink komutları kuyruksuz/idempotent kurallarla taşır.  
**İzleme:** Yeni widget/watch özelliği veri-only kuralını ihlal etmemeli.
