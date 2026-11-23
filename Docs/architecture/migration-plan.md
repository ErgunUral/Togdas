# Toqdas iOS — Migration Plan

**Proje:** ToqdasIOS  
**Tarih:** 22.11.2026  
**Kural:** Bu plan aşamalı geçiş içindir; her adımda mevcut davranış ve testler korunur. "Hazır" iddiası yalnız imzalı telemetri ile doğrulanabilir komut akışlarında kullanılmaz.

---

## 1. Mevcut durum (gerçek)

| Metrik | Değer | Not |
|---|---:|---|
| Swift dosyası (App/Core/Shared/Watch/Widget) | 151 | build dizinleri hariç |
| Birim test | 654 | `swift test --no-parallel` |
| UI test | 14 | XCUITest |
| DashboardView.swift | 246 satır | 4101'den 10 extension'a bölündü |
| BleConnection.swift | 1740 satır | God class, bölünmedi |
| Core/Networking/ToggAPI.swift | 1034 satır | Core'a taşındı, hâlâ monolitik |
| BLEService protokolü | Var | `Core/Protocols/BLEService.swift` |
| DIContainer | Var | `App/DIContainer.swift`, GarageModel tam geçiş yok |
| Swift | 5.0 / tools 5.9 | Swift 6 tam modu bekliyor |

---

## 2. Geçiş ilkeleri

1. **Aşamalı ve geri alınabilir:** Büyük rewrite yok; küçük PR/commit'ler.
2. **Davranış korunur:** Public API ve kullanıcı-görünen akışlar aynı kalır.
3. **Test kapısı:** Her fazda `swift test --no-parallel` yeşil; ilgili Xcode build yeşil.
4. **Protocol-first:** Somut tipe bağımlılığı önce protokolle kes.
5. **Tek sorumluluk:** Önce sınır çiz, sonra taşı.
6. **Ölçülebilir kabul:** "Bitti" = dosya/satır/test/build ölçütüyle.

---

## 3. Fazlar

```mermaid
flowchart LR
    F0[Faz 0\nAltyapı/Protokol] --> F1[Faz 1\nToggAPI bölünmesi]
    F1 --> F2[Faz 2\nBLE bölünmesi]
    F2 --> F3[Faz 3\nDashboard/ViewModel]
    F3 --> F4[Faz 4\nGarageModel/DI]
    F4 --> F5[Faz 5\nNavigation/Coordinator]
    F5 --> F6[Faz 6\nSwift 6 uyumu]
```

### Faz 0 — Altyapı / Protokol (Kısmen tamamlandı)

**Durum:** DIContainer ve `BLEService` protokolü var. GarageModel tam enjeksiyon geçişi yok.

| ID | Görev | Durum | Kabul |
|---|---|---|---|
| P0-01 | `BLEService` protokolü | ✅ | Derleniyor, conformance mevcut |
| P0-02 | `DIContainer` iskelet | ✅ | `live()/mock()` var |
| P0-03 | `ToggAPIClient` protokol yüzeyi | 🟡 Kısmi | ToggAPI Core/Networking'de; tam protokol uyumu netleştirilmeli |
| P0-04 | GarageModel'i DI üzerinden kur | ⬜ | `GarageModel.init` container/protokol alır; davranış aynı |
| P0-05 | Mock/fake envanteri | ⬜ | BLE/API/Store mock'ları test hedefinde kullanılabilir |

**Risk:** Düşük. **Süre:** 1-2 gün.

### Faz 1 — ToggAPI bölünmesi (Kısmen tamamlandı)

**Durum:** `ToggAPI.swift` + `SessionStore.swift` Core/Networking'e taşındı; dosya hâlâ 1034 satır.

| ID | Görev | Durum | Kabul |
|---|---|---|---|
| P1-01 | ToggAPI/SessionStore taşıma | ✅ | Core/Networking altında, build yeşil |
| P1-02 | Endpoint gruplama (Auth, Vehicle, Climate, Drive, Service, Key) | ⬜ | Her grup ayrı dosya/extension; public API korunur |
| P1-03 | `ToggAPIClient` protokolünü stabilize et | ⬜ | Mock ile App testleri yazılabilir |
| P1-04 | Hata/DTO mapleme ayrımı | ⬜ | Network parsing ViewModel/App'ten uzaklaşır |
| P1-05 | API mock entegrasyon testleri | ⬜ | Kritik endpoint'ler için en az 10 test |

**Risk:** Orta. **Süre:** 2-3 gün.

### Faz 2 — BleConnection bölünmesi

**Durum:** 1740 satır tek sınıf. `BLEService` protokolü alt küme yüzeyi veriyor.

| ID | Görev | Durum | Kabul |
|---|---|---|---|
| P2-01 | Sorumluluk haritası çıkar | ⬜ | Transport/Auth/Command/Telemetry/Diagnostic/Pairing sınırları dokümante |
| P2-02 | `BleTransport` ayır (GATT I/O, queue) | ⬜ | Mevcut komut akışı yeşil |
| P2-03 | `BleAuthService` ayır (cert/challenge/key) | ⬜ | READY akışı korunur |
| P2-04 | `BleCommandService` ayır (lock/trunk/windows nonce/ack) | ⬜ | ACK≠fiziksel sonuç kuralı korunur |
| P2-05 | `BleConnection` facade olarak kalır | ⬜ | Public ObservableObject API kırılmaz |
| P2-06 | BLE entegrasyon/mocking testleri | ⬜ | Kritik handshake/command testleri eklenir |

**Risk:** Yüksek (güvenlik kritik). **Süre:** 4-6 gün.

### Faz 3 — DashboardView / ViewModel ayrımı (Kısmen tamamlandı)

**Durum:** DashboardView 246 satır; 10 extension dosyası var. ProximityViewModel iskeleti var.

| ID | Görev | Durum | Kabul |
|---|---|---|---|
| P3-01 | Extension bölmesi | ✅ | 246 satır, build+654 test yeşil |
| P3-02 | ProximityViewModel tam entegrasyon | ⬜ | DashboardView proximity state'i VM'e taşınır |
| P3-03 | ClimateViewModel | ⬜ | Klima state/intent ayrılır |
| P3-04 | DashboardViewModel (orkestrasyon) | ⬜ | View render + intent; iş mantığı VM/policy |
| P3-05 | ViewModel birim testleri | ⬜ | En az 15 test (proximity/climate/command gating) |

**Risk:** Orta. **Süre:** 3-4 gün.

### Faz 4 — GarageModel / DI geçişi

| ID | Görev | Durum | Kabul |
|---|---|---|---|
| P4-01 | GarageModel sorumluluk envanteri | ⬜ | Auth/Vehicle/Sync/Command/Watch ayrımı net |
| P4-02 | Protokol bağımlılıkları enjekte et | ⬜ | `ToggAPIClient`, `BLEService` mocklanabilir |
| P4-03 | Alt koordinatörlere böl | ⬜ | GarageModel < 400 satır hedef |
| P4-04 | App test target kapsamı | ⬜ | Kritik akışlar için birim test |

**Risk:** Orta-Yüksek. **Süre:** 3-4 gün.

### Faz 5 — Navigation / Coordinator

| ID | Görev | Durum | Kabul |
|---|---|---|---|
| P5-01 | NavigationState/Router modeli | ⬜ | Sheet/fullScreenCover kararları tek yerde |
| P5-02 | Deep link haritası | ⬜ | Widget/Shortcut/URL akışları testli |
| P5-03 | Feature bazlı navigation ayrımı | ⬜ | Dashboard kendi iç navigasyonunu izole eder |

**Risk:** Orta. **Süre:** 2-3 gün.

### Faz 6 — Swift 6 uyumu

| ID | Görev | Durum | Kabul |
|---|---|---|---|
| P6-01 | `@unchecked Sendable` envanteri | ⬜ | Gerekçe + kaldırma planı |
| P6-02 | WatchLink Sendable/izolasyon | ⬜ | WCSession delegate güvenli |
| P6-03 | BleConnection izolasyon modeli | ⬜ | @MainActor/actor sınırı net |
| P6-04 | ToggAPI/GarageModel izolasyon | ⬜ | async/await + Combine sınırları net |
| P6-05 | `SWIFT_VERSION=6.0` build yeşil | ⬜ | Xcode build + SPM test yeşil |

**Risk:** Yüksek. **Süre:** 3-5 gün.

---

## 4. Önceliklendirme

| Öncelik | Faz | Neden |
|---:|---|---|
| P0 | P3-02..P3-05 | DashboardView zaten bölündü; ViewModel çıkarımı en düşük riskli devam |
| P0 | P1-02..P1-05 | ToggAPI zaten taşındı; bölme ve mocklama kolay kazanım |
| P1 | P2 | BleConnection en büyük teknik borç; ama dikkatli yapılmalı |
| P1 | P4 | GarageModel DI geçişi test edilebilirliği açar |
| P2 | P5 | Navigation şu an çalışıyor; acil değil |
| P2 | P6 | Swift 5.9 + strict hazırlık yeterli; 6.0 planlı geçiş |

---

## 5. Bağımlılık ve sıralama

```mermaid
graph TD
    P302[P3-02 ProximityViewModel] --> P303[P3-03 ClimateViewModel]
    P303 --> P304[P3-04 DashboardViewModel]
    P102[P1-02 ToggAPI endpoint split] --> P103[P1-03 ToggAPIClient protocol]
    P103 --> P401[P4-02 GarageModel DI]
    P201[P2-01 BLE responsibility map] --> P202[P2-02 BleTransport]
    P202 --> P203[P2-03 BleAuthService]
    P203 --> P204[P2-04 BleCommandService]
    P204 --> P401
    P401 --> P601[P6 Sendable envanteri]
```

---

## 6. Doğrulama kapıları

Her faz sonunda:
- `swift test --no-parallel` yeşil.
- `xcodebuild ... build` (sim) yeşil.
- Değişen akış için ilgili UI/smoke testi çalıştırılmış veya "doğrulanamadı" notu düşülmüş.
- Public davranış değişikliği yoksa changelog/açıklama kısa tutulmuş.
- Güvenlik kritik akışlarda (BLE komut, proximity, key) policy testleri korunmuş.
