# Mimari örnek

## Toqdas mevcut mimarisi

### Modül yapısı

```
Core/              # SPM testli çekirdek
├── Networking/    # ToggAPI, SessionStore
├── (root)         # Policy, Store, Model, UseCase
App/               # SwiftUI views
├── Dashboard/     # Dashboard alt view'leri
Watch/             # Watch app
Widget/            # Widget
Shared/            # WatchLink, VehicleWidgetSnapshot
```

### Bağımlılık yönü

```
App → Core
Watch → Core, Shared
Widget → Core
Shared → Core
```

### Güçlü yönler

- Core SPM test edilebilir (660 test).
- Protocol tabanlı mock (ToggAPIClient, BLEService).
- Guard mekanizmaları (ProximityCycleGuard, AutoUnlockReverifyPolicy).
- Diagnostic logging (BLEDiagnosticReport, WatchDiagnostics).

### İyileştirme alanları

- View-ViewModel sınırları netleştirilmeli.
- Modül bağımlılık kuralları dokümante edilmeli.
- ADR kayıtları eksik.
- Architecture fitness functions yok.