# Toqdas iOS — Implementation Report

**Proje:** ToqdasIOS
**Tarih:** 21.11.2026
**Hazırlayan:** mobile-generator (analiz + uygulama)

---

## 1. İncelenen feature ve modüller

Tüm proje kapsamı analiz edildi (login veya tek ekranla sınırlanmadı).

| Kategori | Dosya Sayısı | Satır | Durum |
|---|---|---|---|
| App (UI + iş mantığı) | 37 | 15.641 | Analiz edildi |
| Core (SPM) | 87 | 12.610 | Analiz edildi |
| Shared | 3 | ~400 | Analiz edildi |
| Widget | 1 | ~200 | Analiz edildi |
| Watch | 2 | ~350 | Analiz edildi |
| Tests | 83 | — | 654 birim test |
| UITests | 11 | ~1.200 | 14 UI test |

**Toplam:** 141 Swift dosyası, 30.161 satır.

### Tespit edilen feature'lar (62 adet)
Kimlik doğrulama, araç yönetimi, dashboard, BLE & dijital anahtar, kilit & cam, yakınlık otomasyonu, klima, şarj & enerji, sürüş deneyimi, sesli komut, anahtar paylaşımı, bakım & servis, widget & watch, ayarlar, tanı & hata yönetimi.

---

## 2. Oluşturulan dosyalar

| Dosya | Amaç |
|---|---|
| `Core/Protocols/BLEService.swift` | BLE servis soyutlaması (protocol) |
| `Core/Protocols/BLEServiceConformance.swift` | `BleConnection: BLEService` conformance |
| `App/DIContainer.swift` | DI container (live + mock) |
| `Docs/architecture/*.md` (6 dosya) | Mimari dokümanlar |
| `specs/*.md` (3 dosya) | Feature plan, screen map, traceability |
| `Docs/testing/*.md` (9 dosya) | Test dokümanları |

---

## 3. Güncellenen dosyalar

| Dosya | Değişiklik |
|---|---|
| `App/DashboardView.swift` | Cooldown (10 sn), pasif giriş uyarısı, auto-unlock reverify, grace, guard reason logging |
| `Core/ProximityAutomation.swift` | Eşik marjı ±7, debounce 4 örnek + 8 sn dwell, AutoUnlockReverifyPolicy |
| `Core/VehicleCommandStatus.swift` | Çözülmüş değer karşılaştırması (JSONEncoder non-determinism fix) |
| `Tests/ProximityAutomationTests.swift` | Yeni eşik/debounce testleri, AutoUnlockReverifyPolicy testleri |
| `Tests/VehicleCommandStatusTests.swift` | Private NotificationCenter enjeksiyonu |
| `Docs/Mimari.md` | Yakınlık eşiği güncelleme notu |

---

## 4. Gerçekleştirilen geliştirmeler

### 4.1 Yakınlık otomasyonu düzeltmeleri (kapı açma/kapanma)
- Eşik marjı ±3 → ±7 (6 dB → 14 dB ölü bant)
- Uzaklaşma debounce: 2 örnek → 4 örnek + 8 sn dwell
- 32 sn yeniden açma (araç 30 sn'de kendi kilitlerse)
- 90 sn kilitleme grace (kapı açılırsa biter)
- Guard reddi nedeniyle loglama

### 4.2 Komut spam engeli
- Manuel komut sonrası 10 sn cooldown (düğmeler pasif)
- Telefon yakındayken (RSSI ≥ −70 dBm) pasif giriş uyarısı

### 4.3 Flaky test düzeltmesi
- Kök neden: `JSONEncoder` non-deterministic key ordering → ham bayt karşılaştırması flaky
- Düzeltme: çözülmüş değer karşılaştırması (`load() == status`)
- 10 ardışık koşu, 0 hata

### 4.4 Mimari dokümanlar
- 6 mimari doküman (overview, dependencies, ADR×12, migration plan 6 faz, testing strategy, project structure)
- 3 spec dosyası (feature plan 62 feature, screen map, traceability)
- 9 test dokümanı

### 4.5 Dependency injection altyapısı
- `BLEService` protocol (Core/Protocols/)
- `DIContainer` (live + mock)
- `MockAPIClient`, `MockBLEService` (test/preview)

---

## 5. Mimari uyumluluk değerlendirmesi

| Kural | Durum |
|---|---|
| Domain izolasyonu | Kısmi (policy'ler Core'da, ToggAPI App'de) |
| Data → Domain | Protocol ile (ToggAPIClient mevcut) |
| DI container | Yeni oluşturuldu (GarageModel refactor bekliyor) |
| Navigation | NavigationStack (Router pattern planlandı) |
| Test edilebilirlik | Core 654 test; App 0 (hedef: 30+) |
| Swift 6 uyumluluğu | Strict concurrency build başarılı |

---

## 6. Build ve test sonuçları

| Kontrol | Sonuç |
|---|---|
| `swift test --no-parallel` | ✅ 654 test, 0 hata (10 koşu) |
| `xcodebuild` (Debug, Simulator) | ✅ SUCCEEDED |
| `xcodebuild` (Release, Archive) | ✅ SUCCEEDED |
| `xcodebuild` (strict concurrency) | ✅ SUCCEEDED |
| iPhone kurulum | ✅ Kurulu (1.0.0 build 2) |
| Watch kurulum | ✅ Kurulu (1.0.0 build 2) |

---

## 7. Giderilen hatalar

1. **Flaky test:** `VehicleCommandStatusTests.testSaveNotifiesSurfacesOncePerActualChange` — JSONEncoder non-deterministic key ordering.
2. **Komut spam'i:** 10 sn cooldown eklendi.
3. **Yakınlık flap:** Eşik marjı ±3 → ±7, debounce 4 örnek + 8 sn.

---

## 8. Kalan teknik borçlar

| # | Sorun | Öncelik | Tahmini Süre |
|---|---|---|---|
| 1 | DashboardView god-file (3.997 satır) | Yüksek | 3 gün |
| 2 | App birim test target'ı (0 test) | Yüksek | 2 gün |
| 3 | ToggAPI → Core/Networking taşıma | Orta | 3 gün |
| 4 | GarageModel → DI Container refactor | Orta | 2 gün |
| 5 | Navigation → Coordinator/Router | Düşük | 2 gün |
| 6 | Swift 6 tam uyumluluk (tools version bump) | Orta | 3 gün |
| 7 | Cam konumu doğrulanamaz (telemetride yok) | Orta | Saha testi |
| 8 | Proximity kalibrasyonu güncel değil (−72/−88 yerine −42/−87) | Orta | Kullanıcı ölçümü |

---

## 9. Olası regresyon riskleri

- Proximity eşik değişikliği: eski kalibrasyonlu cihazlarda davranış değişebilir.
- 10 sn cooldown: hızlı komut gönderimi isteyen kullanıcılar etkilenebilir.
- `VehicleCommandStatusStore.save` byte karşılaştırması → değer karşılaştırması: mevcut stored data (eski format) bir kez daha post eder (tek seferlik).

---

## 10. Sonraki geliştirme önerileri

1. **Proximity saha doğrulaması:** Yeni eşikler/debounce ile araç başında test.
2. **App birim test target'ı:** Xcode GUI'de oluştur, 30+ ViewModel/UseCase testi ekle.
3. **ToggAPI taşıma:** Protocol mevcut, taşıma mekanik; Faz 1 planı hazır.
4. **DashboardView bölme:** Faz 3 planı hazır (ViewModel taşıma).
5. **Swift 6:** `-strict-concurrency=complete` build başarılı; tools version bump + düzeltme.
6. **Android:** F0 saha doğrulaması (kullanıcı kararıyla durduruldu).
EOF
echo "written"