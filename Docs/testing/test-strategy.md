# Toqdas iOS — Test Strategy

**Proje:** ToqdasIOS
**Tarih:** 21.11.2026
**Kaynak:** `Docs/architecture/testing-strategy.md` + `specs/feature-plan.md` + `specs/traceability.md`

---

## 1. Test piramidi (mevcut)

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

## 2. Test seviyeleri

### Unit Tests (Core SPM)
- **Kapsam:** Policy'ler, Store'lar, Modeller, Use Case'ler, Validation, State Machine
- **Çerçeve:** XCTest (SPM) + Swift Testing (Xcode 16+)
- **Durum:** 654 test, yeşil
- **Hedef:** 700+ (edge case + yeni policy'ler)

### Integration Tests
- **Kapsam:** API client (mock HTTP), BLE handshake (simülasyon), GarageModel refresh, Cloud sync
- **Çerçeve:** XCTest + URLProtocol mock
- **Durum:** 0 (eksik — yüksek öncelik)
- **Hedef:** 20+ test

### UI Tests (XCUITest)
- **Kapsam:** Smoke, kritik akışlar, erişilebilirlik
- **Çerçeve:** XCUITest
- **Durum:** 14 test
- **Hedef:** 20+ (proximity, komut akışları)

### Smoke / Regression
- **Smoke:** Uygulama açılıyor, login ekranı, dashboard yükleniyor
- **Regression:** Mevcut feature işlevleri, negatif testler, navigation

---

## 3. Test izolasyonu stratejisi

| Kaynak | İzolasyon yöntemi |
|---|---|
| UserDefaults | `UserDefaults(suiteName: UUID)` |
| NotificationCenter | Özel `NotificationCenter()` instance |
| Date | `now: Date = Date()` parametresi |
| BLE/Network | Protocol tabanlı mock |

---

## 4. ISTQB test tasarım teknikleri

- **Equivalence Partitioning:** Geçerli/geçersiz giriş sınıfları (ör. VIN formatı)
- **Boundary Value Analysis:** RSSI eşikleri (−73, −87), telemetry yaş (15 sn)
- **Decision Table:** Komut kapısı (READY × taze telemetri × kilit durumu)
- **State Transition:** ProximityGate (unknown → near → far), BlePhase
- **Error Guessing:** Zayıf sinyal, bağlantı kopması, eksik telemetri
- **Risk-Based:** Güvenlik kritik (kilit, anahtar paylaşımı) öncelikli

---

## 5. Test veri üretimi

- **Factory pattern:** `TestData.user()`, `TestData.telemetry()`
- **Fixture dosyaları:** `Tests/Fixtures/` (JSON response'lar)
- **Mock servisler:** `MockAPIClient`, `MockBLEService` (DIContainer'da)
- **Gerçek veri kullanılmaz:** Test verileri sentetik

---

## 6. Flaky test yönetimi

- **Kök neden tespit edildi:** `JSONEncoder` anahtar sırası non-deterministik → ham bayt karşılaştırması flaky.
- **Düzeltme:** Çözülmüş değer karşılaştırması (`load() == status`).
- **İzleme:** 10 ardışık koşu, 0 hata.
- **Genel kural:** `Date`/`JSONEncoder` ile ilgili karşılaştırmalarda değer bazlı karşılaştırma kullan.

---

## 7. CI/CD entegrasyonu

```bash
# Birim test
swift test --no-parallel

# UI test
xcodebuild test -project Toqdas.xcodeproj -scheme Toqdas \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -derivedDataPath build \
  -only-testing:ToqdasUITests

# Coverage
xcodebuild test ... -enableCodeCoverage YES
```

---

## 8. Kontrol listesi (her PR için)

- [ ] Yeni kod için test yazıldı
- [ ] Mevcut testler yeşil (`swift test`)
- [ ] UI testleri yeşil (etkilenen akışlar)
- [ ] Coverage düşmedi
- [ ] Edge case'ler test edildi
- [ ] Mock/stub kullanılıyor
- [ ] Test izole (paylaşılan state yok)
EOF
echo "written"