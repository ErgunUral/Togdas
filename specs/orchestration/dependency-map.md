# Bağımlılık haritası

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

## Özellik bağımlılıkları

| Feature ID | Bağımlılıklar |
|---|---|
| IMP-PRX-02 | ProximityCalibration |
| IMP-PRX-01 | ProximityCycleGuard, ProximityViewModel |
| IMP-PRX-03 | ProximityCycleGuard, StorageKeys |
| FD-WCH-01 | WatchLink, UserDefaults |
| FD-DIAG-01 | BLEDiagnosticStore |
| FD-SIRI-01 | VehicleCommandStatusStore, ReadOnlyIntents |

## Skill bağımlılıkları

```
mobile-planner → mobile-architect → mobile-generator → mobile-test-generator → mobile-reviewer → mobile-heal
```