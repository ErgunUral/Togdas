# Dependency map

**Tarih:** 25.11.2026

## Modül bağımlılıkları

```mermaid
graph TD
    App --> Core
    Watch --> Core
    Watch --> Shared
    Widget --> Core
    Shared --> Core
    Core --> Foundation
```

## Component bağımlılıkları

| Component | Bağımlılıklar |
|---|---|
| DashboardView | DashboardViewModel, ProximityViewModel, ClimateViewModel, BleConnection |
| ProximityViewModel | BleConnection, GarageModel, ProximityCycleGuard, ProximityCycleGuardStore |
| ClimateViewModel | ToggAPIClient |
| WatchLink | WCSession, WatchSnapshot |
| ToggAPI | URLSession, SessionStore |

## Sınırlar

- App → Core: izin verilen.
- Watch → Core, Shared: izin verilen.
- Widget → Core: izin verilen.
- Core → Foundation: izin verilen.
- Circular dependency: yasak.