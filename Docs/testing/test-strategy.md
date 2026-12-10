# Toqdas iOS — Test Strategy

**Proje:** ToqdasIOS  
**Tarih:** 23.11.2026  
**Kaynaklar:** `specs/feature-plan.md`, `specs/traceability.md`, `docs/architecture/`, `Package.swift`, `Toqdas.xcodeproj`

## 1. Kapsam

Tüm modüller: BLE/transport, komut politikaları, proximity, klima, şarj, telemetri, anahtar/sertifika, bildirim, store/persistence, dashboard ViewModel/öncelik, araç görseli (F-VEH-05), watch/widget, UI smoke/erişilebilirlik.

## 2. Test Piramidi (güncel)

| Seviye | Araç | Durum | Not |
|---|---:|---|---|
| Unit (SPM/Core) | XCTest, `swift test --no-parallel` | 660/0 geçiyor | `Tests/`, 84 dosya |
| Integration (mock/protocol) | XCTest + URLProtocol/mock/fixture | Kısmi | Ağ/BLE mockları hedef; tam kapsam doğrulanmadı |
| UI (XCUITest) | Xcode `ToqdasUITests` | 12 dosya mevcut, bu turda çalıştırılmadı | Simulator/Xcode koşumuna bağlı |
| Xcode Unit (ToqdasTests) | XCTest | 16/16 geçmiş baz (önceki tur), bu turda tekrar çalıştırılmadı | Hedef üyelikleri doğrulanmalı |

## 3. Risk Bazlı Öncelik

| Risk | Alan | Seviye | Öncelik |
|---|---|---|---|
| P0 | Kilit/cam/komut kapısı, taze imzalı telemetri | Unit+UI | Kritik |
| P0 | BLE bağlanma/handshake/restore | Unit+Integration | Kritik |
| P0 | Anahtar/sertifika/paylaşım | Unit+Integration | Kritik |
| P1 | Proximity eşik/cooldown/reverify | Unit | Yüksek |
| P1 | F-VEH-05 yerel fotoğraf store (VIN izolasyonu, PII yok) | Unit | Yüksek |
| P1 | Dashboard/Climate/Proximity ViewModel state | Unit | Yüksek |
| P2 | Widget/watch snapshot/store | Unit | Orta |
| P2 | Erişilebilirlik/Dark Mode/Dynamic Type | UI | Orta |

## 4. Test Tasarım Teknikleri

- **Equivalence Partitioning**: geçerli/geçersiz VIN, boş veri, izin durumları.
- **Boundary Value Analysis**: RSSI eşikleri, 15 sn telemetri tazeliği, 45 sn bayatlık, 1600px fotoğraf limiti.
- **Decision Table**: READY × taze telemetri × cooldown × lock state.
- **State Transition**: BLE phase, proximity gate, command receipt phase.
- **Error Guessing**: eksik fotoğraf, bozuk veri, UserDefaults suite izolasyonu, watchOS renderer yokluğu.
- **Risk-Based**: güvenlik/komut akışları önce.

## 5. İzolasyon Kuralları

- `UserDefaults(suiteName: UUID().uuidString)` ve `defer` ile temizleme.
- Geçici dosya dizini (`FileManager.temporaryDirectory`) ile store testleri.
- `Date`/clock parametreleştirme; gerçek saat bağımlılığı yok.
- Mock/protocol ile ağ/BLE ayrımı; gerçek backend/üretim verisi yok.
- PII/VIN loglanmaz; test fixture’ları sentetik.

## 6. Çalıştırma Komutları

```bash
# SPM/Core
swift test --no-parallel
swift test --filter VehiclePhotoStoreTests --no-parallel

# Xcode unit (varsa hedef/scheme doğrula)
xcodebuild test -project Toqdas.xcodeproj -scheme Toqdas \
  -destination 'platform=iOS Simulator,id=74A815FB-9E0D-4259-ADDC-49DF02AF950C' \
  -derivedDataPath build-sim \
  -only-testing:ToqdasTests

# UI smoke (varsa)
xcodebuild test -project Toqdas.xcodeproj -scheme Toqdas \
  -destination 'platform=iOS Simulator,id=74A815FB-9E0D-4259-ADDC-49DF02AF950C' \
  -derivedDataPath build-sim \
  -only-testing:ToqdasUITests
```

## 7. Kalite Kapıları

- Yeni/etkilenen mantık için unit test.
- Başarısız test gizlenmez; assertion zayıflatılmaz.
- Flaky adayları değer bazlı karşılaştırma ve izole fixture ile düzeltilir.
- Çalıştırılamayan testler "Not Run" olarak raporlanır.

---

## 9. Ürün keşfi test stratejisi (25.11.2026)

### Yeni özellik testleri

| Özellik | Test Seviyesi | Öncelik |
|---|---|---|
| FD-WCH-01 | Unit + UI | P1 |
| FD-SIRI-01 | Unit | P2 |
| FD-LA-01 | Manual/UI | P2 (POC) |
| FD-DIAG-01 | Unit + UI | P2 |
| IMP-PRX-01 | Unit | P1 |
| IMP-PRX-02 | UI | P1 |
| IMP-PRX-03 | Unit | P2 |

### Test edilebilirlik gereksinimleri

- IMP-PRX-01: Guard kalıcılığı birim testi.
- IMP-PRX-02: UI testi (anahtar kilitli gerekçesi).
- IMP-PRX-03: UserDefaults okuma/yazma testi.
- FD-WCH-01: WatchLink sync kaydı okuma testi.
- FD-SIRI-01: App Intent birim testi.
- FD-DIAG-01: Tanı özeti birim testi.
- FD-LA-01: Manuel test (POC).

### Mevcut test durumu

- SPM: 660 test, 0 fail.
- Xcode ToqdasTests: 16/16 (önceki tur).
- Xcode ToqdasUITests: bu turda koşulmadı.
- Watch build: SUCCEEDED.
