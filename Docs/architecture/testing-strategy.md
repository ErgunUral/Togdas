# Toqdas iOS — Testing Strategy

**Proje:** ToqdasIOS
**Tarih:** 21.11.2026

---

## 1. Test piramidi

```
         ┌───────────┐
         │  E2E/UI   │  14 XCUITest (smoke)
         ├───────────┤
         │ Integration│  0 (hedef: 20+)
         ├───────────┤
         │  Unit     │  654 (Core SPM)
         └───────────┘
```

### Hedef oran
- Birim test: %70 (Core policy/store/model)
- Entegrasyon: %20 (BLE handshake, API mock)
- UI/E2E: %10 (smoke, kritik akışlar)

---

## 2. Test türleri

### 2.1 Birim test (Unit)

**Çerçeve:** XCTest (SPM) + Swift Testing (Xcode 16+)
**Hedef:** Core modülü (654 test mevcut)

**Kapsam:**
- Policy'ler: `BleReconnectPolicy`, `BLECommandPolicy`, `VoiceCommandPolicy`, `ProximityCycleGuard`, `ProximityGate`
- Store'lar: `VehicleCommandStatusStore`, `ChargingSessionStore`, `BLECommandHistoryStore`
- Modeller: `ProximityCalibration`, `LockAckNarration`, `TurkishFormat`
- Use case'ler: (hedef) `LoginUseCase`, `LockVehicleUseCase`

**Kalıp:**
```swift
func testPolicyRejectsStaleTelemetry() {
    let telemetry = BleTelemetry(receivedAt: Date().addingTimeInterval(-20))
    let rejection = BLECommandPolicy.rejection(code: 1, linkReady: true, telemetry: telemetry)
    XCTAssertEqual(rejection, .telemetryStale)
}
```

**Kurallar:**
- Her test tek bir davranış test eder.
- `now: Date` parametresi ile deterministik.
- Mock/stub kullan (gerçek ağ/DB yok).
- Test adı davranışını açıklar: `testLockRejectsWhenTelemetryStale`.

### 2.2 Entegrasyon test (Integration)

**Çerçeve:** XCTest + URLProtocol mock
**Hedef:** API client, BLE handshake (simülasyon)

**Kapsam:**
- `ToggAPI` endpoint'leri (mock HTTP response)
- `BleConnection` handshake (mock peripheral)
- `GarageModel` refresh akışı
- Cloud snapshot sync

**Kalıp:**
```swift
final class ToggAPITests: XCTestCase {
    func testVehiclesParsesResponse() async throws {
        let mock = MockURLProtocol(response: vehiclesJSON)
        let api = ToggAPI(session: URLSession(configuration: .ephemeral, delegate: mock))
        let vehicles = try await api.vehicles()
        XCTAssertEqual(vehicles.count, 2)
    }
}
```

### 2.3 UI test (XCUITest)

**Çerçeve:** XCUITest
**Hedef:** Kritik kullanıcı akışları

**Kapsam:**
- Login flow
- Dashboard komutları (kilit, cam)
- Proximity kalibrasyonu
- Voice sheet
- Error banner

**Kalıp:**
```swift
func testLockButtonDisablesWhenNotReady() {
    let app = XCUIApplication()
    app.launch()
    // commandsReady false iken düğme pasif
    XCTAssertFalse(app.buttons["Kilitle"].isEnabled)
}
```

### 2.4 Smoke / Regression

**Çerçeve:** XCUITest + E2EHarness (debug)
**Hedef:** Build sonrası temel akışlar

**Kapsam:**
- Uygulama açılıyor
- Login ekranı görünüyor
- Dashboard yükleniyor (test fixture ile)

---

## 3. Test izolasyonu

### UserDefaults
```swift
private var testDefaults: UserDefaults {
    UserDefaults(suiteName: "test.\(UUID().uuidString)")!
}
```

### NotificationCenter
```swift
let center = NotificationCenter()
// observer ve post aynı center
```

### Date
```swift
func calculate(now: Date = Date()) -> Int
// test: calculate(now: fixedDate)
```

### BLE / Network
```swift
// Protocol tabanlı mock
struct MockBLEService: BLEService { ... }
struct MockAPIClient: APIClient { ... }
```

---

## 4. Mock / Stub / Spy

### Mock (stub + spy)
```swift
final class MockBLEService: BLEService {
    var lockCalled = false
    var lockResult = true

    func lock() -> Bool {
        lockCalled = true
        return lockResult
    }
}
```

### Fake (basit implementasyon)
```swift
struct FakeUserRepository: UserRepository {
    func fetch(id: String) async throws -> User {
        User(id: id, name: "Fake")
    }
}
```

### Spy (çağrı kaydı)
```swift
final class SpyAnalytics: AnalyticsService {
    private(set) var events: [String] = []
    func track(_ event: String) { events.append(event) }
}
```

---

## 5. Test veri üretimi

### Factory pattern
```swift
enum TestData {
    static func user(id: String = "1", name: String = "Test") -> User {
        User(id: id, name: name)
    }
    static func telemetry(locked: Bool? = nil, receivedAt: Date = Date()) -> BleTelemetry {
        BleTelemetry(isLocked: locked, receivedAt: receivedAt, ...)
    }
}
```

### Fixture dosyaları
- `Tests/Fixtures/` dizininde JSON response dosyaları.
- `Bundle(for:).url(forResource:withExtension:)` ile yükle.

---

## 6. Negative / Edge case testleri

Her policy/store için:
- `nil` giriş
- Boş string
- Boundary değerler (0, -1, max)
- Eski telemetri (15 sn+)
- Geçersiz kalibrasyon (ayrım < 14 dB)
- Bağlantı kopması sırasında komut
- Çift komut (dedup)
- Tekrar eden aynı içerik (idempotency)

---

## 7. Test hedefleri (Xcode)

### Mevcut
| Target | Framework | Test sayısı | Kapsam |
|---|---|---|---|
| ToqdasCoreTests | XCTest (SPM) | 654 | Core policy/store/model |
| ToqdasUITests | XCUITest | 14 | Smoke/flow |

### Hedef (Faz 3 sonrası)
| Target | Framework | Test sayısı (hedef) | Kapsam |
|---|---|---|---|
| ToqdasCoreTests | XCTest (SPM) | 700+ | Core |
| ToqdasAppTests | XCTest (Xcode) | 30+ | ViewModel, UseCase |
| ToqdasUITests | XCUITest | 20+ | Smoke, kritik akışlar |

---

## 8. CI/CD entegrasyonu

```bash
# Birim test (CI)
swift test --no-parallel

# UI test (simülatör)
xcodebuild test -project Toqdas.xcodeproj -scheme Toqdas \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -derivedDataPath build \
  -only-testing:ToqdasUITests

# Coverage
xcodebuild test ... -enableCodeCoverage YES
xcrun xccov view --report build/Logs/Test/*.xcresult
```

---

## 9. Test yazma kuralları

1. **Tek davranış:** Her test tek bir şeyi test eder.
2. **Açıklayıcı ad:** `testLockRejectsWhenTelemetryStale` (ne, ne zaman, ne beklenir).
3. **Arrange-Act-Assert:** Üç bölüm açıkça ayrı.
4. **Mock kullan:** Gerçek ağ/DB/BLE yok.
5. **Deterministik:** Sabit tarih, sabit veri, rastgele değer yok.
6. **Hızlı:** Her test < 1 sn.
7. **İzole:** Paylaşılan state yok, her test bağımsız.
8. **Temizlik:** `defer` ile observer kaldır, temp dosya sil.

---

## 10. Kontrol listesi (her PR için)

- [ ] Yeni kod için test yazıldı
- [ ] Mevcut testler yeşil (`swift test`)
- [ ] UI testleri yeşil (etkilenen akışlar)
- [ ] Coverage düşmedi
- [ ] Edge case'ler test edildi
- [ ] Mock/stub kullanılıyor (gerçek servis yok)
EOF
echo "written"