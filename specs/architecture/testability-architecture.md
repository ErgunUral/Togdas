# Test edilebilirlik mimarisi

**Tarih:** 25.11.2026

## Test edilebilirlik teknikleri

- Protocol abstraction: `ToggAPIClient`, `BLEService`, `SessionStoring`.
- Dependency injection: `DIContainer`.
- Mock: sahte implementasyon.
- Stub: sabit değer döndüren.
- Fake: basit implementasyon.
- Spy: çağrı kaydeden.
- Test fixture: test verisi.
- Deterministic clock: `now: Date = Date()`.
- Test scheduler: Combine scheduler.
- Network simulation: URLProtocol mock.

## Test sınırları

| Bileşen | Unit | Integration | UI |
|---|---|---|---|
| Core Policy | ✅ | — | — |
| Core Store | ✅ | — | — |
| ViewModel | ✅ | — | — |
| View | — | — | ✅ |
| Service | — | ✅ | — |
| Repository | — | ✅ | — |

## Toqdas test yapısı

- SPM: `Tests/` (84 dosya, 664 test).
- Xcode Unit: `ToqdasTests` (16/16).
- Xcode UI: `ToqdasUITests` (12 dosya).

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