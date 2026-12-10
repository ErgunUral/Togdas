# Implementation Handoff

**Tarih:** 25.11.2026

## Genel

Onaylanmış mimari tasarımı mobile-generator'a aktar.

## Modül sınırları

- App → Core bağımlı.
- Watch → Core, Shared bağımlı.
- Widget → Core bağımlı.
- Shared → Core bağımlı.

## Component sorumlulukları

- `BleConnection`: BLE bağlantı, komut gönderimi.
- `DashboardViewModel`: tab, telemetry, error state.
- `ProximityViewModel`: yakınlık state ve mantığı.
- `ClimateViewModel`: klima state ve API.
- `WatchLink`: WCSession köprüsü.
- `ToggAPI`: REST/gRPC client.

## Interface contracts

- `ToggAPIClient`: API soyutlaması.
- `BLEService`: BLE soyutlaması.
- `SessionStoring`: Session soyutlaması.
- `NotificationPosting`: Bildirim soyutlaması.

## Security guards

- Komut kapısı: READY + taze telemetri (15 sn).
- Onay: Kullanıcı onayı.
- ACK ≠ sonuç. "Hazır" yalnız powerState == 4.
- Yakınlık guard: tek bilet.
- Arka plan: komut yok.

## Testability requirements

- Protocol abstraction.
- Dependency injection.
- Mock/stub/fake.
- Deterministic clock.

## Open decisions

- KARAR-AÇIK-DIS-01..03
- KARAR-AÇIK-WUI-01..03