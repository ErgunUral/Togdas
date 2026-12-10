# Feature architecture

**Tarih:** 25.11.2026  
**Kapsam:** Onaylanmış ve geliştirilmiş özelliklerin teknik mimarisi.

## Modül sınırları

| Modül | Sorumluluk | Bağımlılık |
|---|---|---|
| Core | İş kuralları, policy, store | Foundation |
| App | SwiftUI views, ViewModel | Core |
| Watch | Watch app, snapshot | Core, Shared |
| Widget | Salt okunur widget | Core |
| Shared | WatchLink, VehicleWidgetSnapshot | Core |

## Component sorumlulukları

| Component | Sorumluluk | Interface | Dependencies |
|---|---|---|---|
| BleConnection | BLE bağlantı, komut | BLETransporting | CoreBluetooth |
| DashboardViewModel | Tab, telemetry, error | ObservableObject | BleConnection, GarageModel |
| ProximityViewModel | Yakınlık state ve mantığı | ObservableObject | BleConnection, GarageModel |
| ClimateViewModel | Klima state ve API | ObservableObject | ToggAPIClient |
| WatchLink | WCSession köprüsü | WCSessionDelegate | WatchConnectivity |
| ToggAPI | REST/gRPC client | ToggAPIClient | URLSession |
| ProximityCycleGuard | Tek bilet guard | Equatable, Codable | Foundation |
| ProximityCycleGuardStore | Guard kalıcılığı | — | KeyValueStore |

## State management

- `@MainActor` ile UI state izolasyonu.
- `ObservableObject` + `@Published` ile state yayınlama.
- `actor` ile paylaşılan state izolasyonu.
- State geçişleri guard ile kontrol edilir.

## Data flow

```
View → ViewModel → Service → Repository → DataSource
```

## Security boundaries

```
UI → ViewModel → Service → Core → BLE/Network → Araç
```

Her katman kendi güvenlik kontrolünü yapar.

## Testability

- Protocol abstraction: `ToggAPIClient`, `BLEService`, `SessionStoring`.
- Dependency injection: `DIContainer`.
- Mock/stub: test için sahte implementasyon.
- Deterministic clock: `now: Date = Date()`.

## Mimari kararlar

- ADR kayıtları `specs/architecture/adr/` dizininde.
- Mevcut ADR kaydı yok (henüz oluşturulmadı).