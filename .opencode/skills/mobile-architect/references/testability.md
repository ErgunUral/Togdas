# Testability

## Test edilebilirlik mimarisi

Mimariyi test edilebilirlik açısından değerlendir.

Aşağıdaki alanları destekleyecek teknik sınırları belirle:

- Unit Testing
- Integration Testing
- UI Testing
- Contract Testing
- Regression Testing
- Security Testing
- Performance Testing
- Accessibility Testing
- State Transition Testing
- Concurrency Testing
- Offline Testing
- Failure Recovery Testing
- WatchConnectivity Testing

## Test edilebilirlik teknikleri

- **Protocol abstraction:** Bağımlılıkları protocol ile soyutla.
- **Dependency injection:** Constructor injection.
- **Mock:** Sahte implementasyon.
- **Stub:** Sabit değer döndüren.
- **Fake:** Basit implementasyon.
- **Spy:** Çağrı kaydeden.
- **Test fixture:** Test verisi.
- **Deterministic clock:** `now: Date = Date()`.
- **Test scheduler:** Combine scheduler.
- **Network simulation:** URLProtocol mock.

## Test sınırları

Her mimari bileşen için:

- **Unit test:** Saf fonksiyonlar, policy, store.
- **Integration test:** Repository + Service.
- **UI test:** Ekran akışı, XCUITest.
- **Contract test:** API sözleşmesi.
- **Security test:** Guard mekanizmaları.
- **Performance test:** Launch, render, memory.

## Toqdas test yapısı

- **SPM:** `Tests/` (84 dosya, 660 test).
- **Xcode Unit:** `ToqdasTests` (16/16).
- **Xcode UI:** `ToqdasUITests` (12 dosya).

## Test izolasyonu

| Kaynak | İzolasyon |
|---|---|
| UserDefaults | `UserDefaults(suiteName: UUID().uuidString)` |
| NotificationCenter | Özel `NotificationCenter()` instance |
| Date | `now: Date = Date()` parametresi |
| BLE/Network | Protocol tabanlı mock |
| FileManager | Geçici dizin |

## Zamana bağlı veri tazeliği

- `now: Date = Date()` parametresi.
- Test'te sabit tarih kullan.
- `ProximityRSSIPolicy.isFresh(sampledAt:now:profile:)`.
- `VehicleStateSnapshotStore` yaş kontrolü.

## Test edilebilirlik adına güvenlik zayıflatma

Test edilebilirlik adına production güvenlik kurallarını zayıflatma.

- Guard mekanizmalarını devre dışı bırakma.
- Onay kapısını bypass etme.
- Yetki kontrolünü atlama.

## mobile-test-generator entegrasyonu

Testability gereksinimlerini `mobile-test-generator`'a aktar.

- Test sınırlarını belirle.
- Risk bazlı test önerileri oluştur.
- Mimari doğrulama kriterlerini tanımla.