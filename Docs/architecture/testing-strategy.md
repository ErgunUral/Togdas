# Toqdas iOS — Testing Strategy

**Proje:** ToqdasIOS  
**Tarih:** 22.11.2026  
**Hedef:** Güvenlik kritik BLE/yakınlık/komut akışlarını regresyona karşı korumak; App katmanını test edilebilir hale getirmek.

---

## 1. Mevcut durum

| Katman | Çerçeve | Mevcut | Durum |
|---|---|---:|---|
| Core birim test | XCTest (SPM) | 654 test / 83 dosya | Güçlü |
| App birim test | Swift Testing (Xcode target) | `ToqdasTests` iskeleti mevcut | Başlangıç |
| UI smoke | XCUITest | 14 test / 11 dosya | Sınırlı |
| Entegrasyon | XCTest + mock | Ad-hoc | Yetersiz |
| E2E/cihaz | Manuel + E2EHarness | Kısmi | Saha bağımlı |

**Komutlar:**
```bash
swift test --no-parallel
xcodebuild -project Toqdas.xcodeproj -scheme Toqdas -configuration Debug \
  -destination 'platform=iOS Simulator,id=<SIM_ID>' -derivedDataPath build-sim build
```

---

## 2. Test piramidi hedefi

```mermaid
flowchart TB
    E2E["E2E / Device Smoke\n(az, kritik)"]
    UI["UI / XCUITest\n(kritik akışlar)"]
    INT["Integration\n(API mock, BLE handshake, store+policy)"]
    UNIT["Unit\n(policy, store, model, viewmodel)"]

    UNIT --> INT --> UI --> E2E
```

| Tür | Hedef oran | Odak |
|---|---:|---|
| Unit | %65 | Policy, store, model, ViewModel, format/parse |
| Integration | %20 | ToggAPI mock, BLE akış simülasyonu, persistence |
| UI | %10 | Login, dashboard komut, proximity sheet, error state |
| E2E/device | %5 | Gerçek araç/BLE doğrulaması (manuel/yarı otomatik) |

---

## 3. Test kapsamı

### 3.1 Birim test (Core) — korunacak

**Öncelikli alanlar:**
- `BLECommandPolicy` — READY/taze telemetri/lock-state kapısı.
- `ProximityGate`, `ProximityCycleGuard`, `AutoUnlockReverifyPolicy` — flap, dwell, reverify, grace.
- `LockAckNarration`, `VehicleCommandStatus` — ACK≠fiziksel sonuç sözlüğü.
- `VoiceCommandPolicy/Parser` — niyet ayrımı, onay gerektiren komutlar.
- Store'lar — `VehicleCommandStatusStore` dedup, `ChargingSessionStore`, `CloudSnapshotStore`.

**Kural:** Bug fix önce failing test ile yazılır (mümkünse).

### 3.2 Birim test (App) — büyütülecek

Hedef ilk 30 test:

| Alan | Test fikri | Öncelik |
|---|---|---|
| DashboardViewModel | komut butonu hazır/pasif durumu | P0 |
| ProximityViewModel | cooldown, reverify, deferred lock geçişleri | P0 |
| ClimateViewModel | setpoint/active state dönüşümü | P1 |
| GarageModel/Auth | signedIn/session refresh hata akışı | P1 |
| Watch/Widget mapping | snapshot/command status mapleme | P1 |
| Error mapping | `UserFacingError` sunumu | P2 |

### 3.3 Entegrasyon test

| Alan | Yaklaşım |
|---|---|
| ToggAPI | `URLProtocol` stub veya mock `ToggAPIClient` ile endpoint parse/hata |
| BLE | `BLEService` mock + policy/store gerçek; gerçek CoreBluetooth yerine sahte transport |
| Persistence | Test-local UserDefaults suite, geçici dosya, Keychain mock |
| WatchLink | Mesaj encode/decode ve command/result mapping (platform bağımlılığını izole et) |

### 3.4 UI / smoke

Kritik XCUITest akışları:
- Login ekranı görünür, hata banner gösterimi.
- Dashboard komut butonları `commandsReady=false` iken pasif.
- Kilit komutu sonrası "doğrulama bekleniyor/doğrulanamadı" metni (fixture).
- Proximity sheet açılır, profil/kalibrasyon alanları görünür.
- Voice sheet aç/kapat, onay gerektiren komut metni.

### 3.5 Cihaz/saha (manuel)

Otomasyonla doğrulanamayanlar "doğrulanamadı" olarak raporlanır:
- Gerçek araçta proximity yaklaş/uzaklaş.
- Kapı açıkken otomatik kilit engeli.
- Reverify ve grace logları.
- Cam konumu doğrulaması.

---

## 4. Test izolasyonu kuralları

| Kaynak | İzolasyon |
|---|---|
| UserDefaults | `UserDefaults(suiteName: "test.\(UUID().uuidString)")!` |
| NotificationCenter | Test-local `NotificationCenter()` enjekte et |
| Date/Zaman | `now: Date = Date()` parametresi; sabit tarih kullan |
| UUID | Gerekirse deterministic factory |
| Ağ | Mock `ToggAPIClient` / `URLProtocol` |
| BLE | `MockBLEService` / sahte transport; CoreBluetooth'a doğrudan bağımlanma |
| Keychain | Test-double veya protocol wrapper |

**Flaky önleme:** `sleep` yok; deterministik bekleme. Async testlerde timeout ve explicit expectation kullan.

---

## 5. Mock / Fake rehberi

```mermaid
classDiagram
    class BLEService {
      <<protocol>>
      +state
      +telemetry
      +lock() Bool
      +unlock() Bool
    }
    class MockBLEService {
      +state
      +telemetry
      +lockResult Bool
      +lockCallCount Int
    }
    class ToggAPIClient {
      <<protocol>>
      +vehicles() [Vehicle]
      +details(for) String
    }
    class MockAPIClient {
      +vehiclesResult
      +calls [String]
    }
    BLEService <|.. MockBLEService
    ToggAPIClient <|.. MockAPIClient
```

**Tercih:** Karmaşık davranışta fake, çağrı doğrulamada spy, basit sabit yanıtta stub.

---

## 6. CI / kalite kapısı

| Aşama | Komut | Zorunlu |
|---|---|---|
| Core test | `swift test --no-parallel` | Evet |
| App build | `xcodebuild ... build` | Evet |
| UI smoke | XCUITest kritik set | PR/önemli değişiklikte |
| Swift 6 probe | `SWIFT_VERSION=6.0` geçici build | Faz 6'da |

**Raporlama:** Başarısız test sayısı, flaky şüphesi, doğrulanamayan saha adımları açık yazılır.

---

## 7. Güvenlik kritik test matrisi

| Akış | Beklenen | Test türü |
|---|---|---|
| Komut kapısı | READY + taze telemetri yoksa komut reddedilir | Unit |
| ACK | ACK gelince "başarılı" yazılmaz; telemetri doğrular | Unit/UI |
| Proximity unlock | Tek bilet, cooldown, reverify | Unit |
| Proximity lock | Kapı açıkken engel, dwell, grace | Unit |
| Watch komutu | Kuyruksuz, süresi dolmuş istek çalışmaz | Integration/Unit |
| Widget | Komut göndermez, sadece görüntüler | UI/Unit |
| Key material | WatchConnectivity payload'ında token/özel anahtar yok | Unit/review |

---

## 8. Boşluklar ve sonraki adımlar

1. `ToqdasTests` (App) içine ViewModel/policy-UI mapping testleri ekle.
2. ToggAPI endpoint parsing için mock tabanlı entegrasyon testleri yaz.
3. BleConnection bölünmesi öncesi mevcut davranışı karakterize eden testler ekle.
4. UI smoke setini "komut hazır değil" ve "doğrulama bekleniyor" durumlarıyla genişlet.
5. Flaky testleri quarantine yerine kök nedenle düzelt (mevcut `VehicleCommandStatusTests` örneği).