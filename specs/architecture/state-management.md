# State management

**Tarih:** 25.11.2026

## State sahipliği

| Kapsam | Araç | Örnek |
|---|---|---|
| Tek view içi | `@State` | `showCommands`, `vehiclePhoto` |
| View sahipliğinde | `@StateObject` | `vm`, `proximity` |
| Paylaşılan servis | `@Observable` / Combine | `BleConnection` |
| App-level | `@EnvironmentObject` | `GarageModel` |

## State geçişleri

### Proximity state
- `unknown` → `near` → `far` → `near` (döngü)
- `near` → `far` (uzaklaşma, 4 ardışık örnek)
- Guard: yeni uzak-geri yaklaşma kanıtı gerekli

### BLE state
- `idle` → `connecting` → `authenticating` → `ready` → `idle`
- `ready` → `disconnected` → `connecting` (reconnect)

### Command state
- `idle` → `queued` → `sent` → `acknowledged` → `verified` / `failed`

### Watch state
- `waiting` → `connected` → `stale` → `connected`
- `connected` → `disconnected` → `waiting`

## State ve concurrency

- `@MainActor` ile UI state izolasyonu.
- `actor` ile paylaşılan state izolasyonu.
- `Sendable` ile state transferi.