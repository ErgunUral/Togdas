# Toqdas iOS — Migration Plan

**Proje:** ToqdasIOS
**Tarih:** 21.11.2026
**Kural:** Bu aşamada kaynak kod değiştirilmez; yalnızca plan dokümante edilir.

---

## 1. Mevcut durum özeti

| Metrik | Değer |
|---|---|
| Toplam Swift dosyası | 136 |
| Toplam satır | 30.161 |
| En büyük dosya | DashboardView.swift (3.997 satır) |
| Core (SPM) | 87 dosya / 12.610 satır |
| App | 37 dosya / 15.641 satır |
| Birim test | 654 (Core) |
| UI test | 14 (XCUITest) |
| App birim test | 0 |

---

## 2. Geçiş stratejisi

### İlkeler
1. **Aşamalı:** Tümünü yeniden yazmak yerine, mevcut kodu koruyarak katmanları ayır.
2. **Protocol-first:** Önce protocol'leri tanımla, sonra implementasyonları taşı.
3. **Test koruması:** Her taşıma adımında mevcut testler yeşil kalmalı.
4. **Geriye dönük uyumlu:** Public API sözleşmeleri korunur.
5. **Tek seferde bir modül:** Büyük bang'ler yerine küçük, doğrulanabilir adımlar.

### Faz sırası

```
Faz 0: Altyapı (DI container, protocol'ler)
  ↓
Faz 1: ToggAPI → Core/Networking
  ↓
Faz 2: BleConnection → Core/BLE (bölünme)
  ↓
Faz 3: DashboardView → Features/Dashboard (bölünme)
  ↓
Faz 4: GarageModel → DI Container
  ↓
Faz 5: Navigation → Coordinator/Router
  ↓
Faz 6: Swift 6 uyumluluğu
```

---

## 3. Faz detayları

### Faz 0: Altyapı (tahmini: 2 gün)

**Hedef:** DI container ve temel protocol'leri tanımla.

**Görevler:**
| ID | Görev | Süre | Doğrulama |
|---|---|---|---|
| P0-01 | `APIClient` protocol tanımla | 1h | Derleme |
| P0-02 | `BLEService` protocol tanımla | 1h | Derleme |
| P0-03 | `PreferenceStore` protocol tanımla | 1h | Derleme |
| P0-04 | `DIContainer` struct oluştur | 2h | Derleme + test |
| P0-05 | `GarageModel`'e container enjekte et | 2h | Build yeşil |
| P0-06 | Mevcut testleri çalıştır (regresyon) | 1h | 654 test yeşil |

**Risk:** Düşük. Protocol'ler mevcut sınıfların arayüzlerini aynen kopyalar.

**Çıktı:** `Core/Protocols/`, `App/DIContainer.swift`

---

### Faz 1: ToggAPI → Core/Networking (tahmini: 3 gün)

**Hedef:** ToggAPI'yi Core'a taşı, protocol ile soyutla.

**Görevler:**
| ID | Görev | Süre | Doğrulama |
|---|---|---|---|
| P1-01 | `ToggAPI` → `Core/Networking/ToggAPIClient` taşı | 2h | Derleme |
| P1-02 | `APIClient` protocol'ü implement et | 2h | Derleme |
| P1-03 | Endpoint'leri alt sınıflara böl (Auth, Vehicle, Climate, Drive, Service) | 4h | Derleme |
| P1-04 | `GarageModel`'de `api` → `APIClient` olarak kullan | 1h | Build yeşil |
| P1-05 | Mock `APIClient` ile birim test yaz (5 test) | 3h | Test yeşil |
| P1-06 | Mevcut testleri çalıştır | 1h | 654+ test yeşil |

**Risk:** Orta. ToggAPI 1.034 satır, 20+ endpoint. Taşıma sırasında import/visibility hataları olabilir.

**Çıktı:** `Core/Networking/` dizini, `APIClient` protocol, 5 yeni test.

---

### Faz 2: BleConnection → Core/BLE (tahmini: 4 gün)

**Hedef:** BleConnection'ı (1.740 satır) sorumluluklarına göre böl.

**Görevler:**
| ID | Görev | Süre | Doğrulama |
|---|---|---|---|
| P2-01 | `BLEService` protocol tanımla | 1h | Derleme |
| P2-02 | `BleConnection` → `BleTransport` (GATT I/O) + `BleAuthService` (sertifika) + `BleCommandService` (komutlar) | 8h | Derleme |
| P2-03 | `BleConnection` facade olarak koru (geriye dönük uyum) | 2h | Build yeşil |
| P2-04 | Alt servisler için birim test yaz (10 test) | 4h | Test yeşil |
| P2-05 | `BleLinkCoordinator`'ı yeni servislerle güncelle | 2h | Build yeşil |
| P2-06 | Mevcut testleri çalıştır | 1h | 664+ test yeşil |

**Risk:** Yüksek. BleConnection en karmaşık modül. GATT state machine, sertifika akışı, komut nonce yönetimi.

**Çıktı:** `Core/BLE/` dizini, 3 alt servis, 10 yeni test.

---

### Faz 3: DashboardView → Features/Dashboard (tahmini: 3 gün)

**Hedef:** DashboardView (3.997 satır) → < 500 satır ana view + alt component'ler.

**Mevcut durum:** Faz A tamamlandı (8 alt tip `App/Dashboard/`'a taşındı, 3592→2567 satır). Faz B (Core'a taşıma) devam ediyor.

**Görevler:**
| ID | Görev | Süre | Doğrulama |
|---|---|---|---|
| P3-01 | `DashboardViewModel` oluştur (state + iş mantığı) | 4h | Derleme |
| P3-02 | Proximity mantığını `ProximityViewModel`'e taşı | 3h | Derleme |
| P3-03 | Climate mantığını `ClimateViewModel`'e taşı | 2h | Derleme |
| P3-04 | DashboardView → 500 satır altına indir | 4h | Build yeşil |
| P3-05 | ViewModel birim testleri yaz (15 test) | 4h | Test yeşil |
| P3-06 | Mevcut testleri çalıştır | 1h | 679+ test yeşil |

**Risk:** Orta. Faz A/B deneyimi var, ama proximity ve climate karmaşık.

**Çıktı:** `Features/Dashboard/`, 3 ViewModel, 15 yeni test.

---

### Faz 4: GarageModel → DI Container (tahmini: 2 gün)

**Hedef:** Monolitik `GarageModel`'i protocol tabanlı DI container ile değiştir.

**Görevler:**
| ID | Görev | Süre | Doğrulama |
|---|---|---|---|
| P4-01 | `DIContainer` protocol'leri tanımla | 2h | Derleme |
| P4-02 | `GarageModel`'i container'dan bağımlılık alacak şekilde refactor et | 4h | Build yeşil |
| P4-03 | Preview/test için mock container oluştur | 2h | Derleme |
| P4-04 | Mevcut testleri çalıştır | 1h | Test yeşil |

**Risk:** Orta. GarageModel 40+ `@Published` property; taşıma sırasında state yönetimi bozulabilir.

**Çıktı:** `App/DIContainer.swift`, mock container.

---

### Faz 5: Navigation → Coordinator/Router (tahmini: 2 gün)

**Hedef:** `NavigationStack` + sheet yönetimi → Router pattern.

**Görevler:**
| ID | Görev | Süre | Doğrulama |
|---|---|---|---|
| P5-01 | `AppRouter` (enum-based route) tanımla | 2h | Derleme |
| P5-02 | Sheet/presentation yönetimi merkezileştir | 3h | Build yeşil |
| P5-03 | Deep link handling → Router | 2h | Build yeşil |
| P5-04 | Unit test (route parsing) | 2h | Test yeşil |

**Risk:** Düşük-Orta. NavigationStack zaten değer tabanlı; Router sarmalayıcı ekler.

**Çıktı:** `App/Navigation/AppRouter.swift`, 5 test.

---

### Faz 6: Swift 6 uyumluluğu (tahmini: 3 gün)

**Hedef:** Strict concurrency, Sendable conformance, actor izolasyonu.

**Görevler:**
| ID | Görev | Süre | Doğrulama |
|---|---|---|---|
| P6-01 | `-strict-concurrency=complete` ile derleme, hataları listele | 1h | Derleme |
| P6-02 | `@unchecked Sendable` (2 yer) düzelt | 2h | Derleme |
| P6-03 | `Sendable` conformance ekle (gerekli tipler) | 4h | Derleme |
| P6-04 | `nonisolated` kullanımını değerlendir | 2h | Derleme |
| P6-05 | Tüm testleri çalıştır | 1h | 684+ test yeşil |

**Risk:** Orta. Concurrency hataları derleme zamanında yakalanır; düzeltme mekanik.

**Çıktı:** Swift 6 uyumlu kod tabanı.

---

## 4. Toplam süre tahmini

| Faz | Süre | Bağımlılık |
|---|---|---|
| Faz 0: Altyapı | 2 gün | — |
| Faz 1: ToggAPI | 3 gün | Faz 0 |
| Faz 2: BleConnection | 4 gün | Faz 0 |
| Faz 3: DashboardView | 3 gün | Faz 1 (opsiyonel) |
| Faz 4: DI Container | 2 gün | Faz 1, 2 |
| Faz 5: Navigation | 2 gün | Faz 4 |
| Faz 6: Swift 6 | 3 gün | Tüm fazlar |
| **Toplam** | **~19 gün** | |

---

## 5. Risk matrisi

| Risk | Olasılık | Etki | Azaltma |
|---|---|---|---|
| BleConnection bölünmesi sırasında regresyon | Yüksek | Yüksek | Alt servisler ayrı test, facade koru |
| DashboardView state yönetimi bozulması | Orta | Yüksek | ViewModel testleri, incremental taşıma |
| ToggAPI taşıma sırasında import hataları | Orta | Orta | Protocol-first, facade pattern |
| Swift 6 concurrency hataları | Yüksek | Düşük | Aşamalı, `-strict-concurrency=complete` |
| Test suite bozulması | Orta | Yüksek | Her faz sonunda tam test koşusu |

---

## 6. Doğrulama kriterleri

Her faz sonunda:
- [ ] `swift test` yeşil (654+ test)
- [ ] `xcodebuild` (Toqdas scheme) başarılı
- [ ] UI testleri (14) yeşil
- [ ] Cihazda smoke test (kullanıcı)
- [ ] Git commit (her faz ayrı commit)

---

## 7. Başarı kriterleri

- [ ] DashboardView < 500 satır
- [ ] BleConnection < 500 satır (facade + 3 alt servis)
- [ ] ToggAPI Core'da, protocol ile soyutlanmış
- [ ] App birim test target'ı mevcut (min 30 test)
- [ ] Swift 6 uyumlu
- [ ] Teknik borç (yüksek) 4 madde çözülmüş
EOF
echo "written"