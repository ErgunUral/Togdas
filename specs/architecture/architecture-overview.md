# Mimari genel bakış

**Tarih:** 25.11.2026

## Mimari yaklaşım

Modüler monolit. Core SPM testli çekirdek. App SwiftUI. Watch ve Widget ayrı target.

## Modül yapısı

```
Core/              # SPM testli çekirdek (92 dosya)
├── Networking/    # ToggAPI, SessionStore
├── (root)         # Policy, Store, Model, UseCase
App/               # SwiftUI views (58 dosya)
├── Dashboard/     # Dashboard alt view'leri
Watch/             # Watch app (1 dosya)
Widget/            # Widget (1 dosya)
Shared/            # WatchLink, VehicleWidgetSnapshot
```

## Bağımlılık yönü

```
App → Core
Watch → Core, Shared
Widget → Core
Shared → Core
Core → Foundation
```

## Güçlü yönler

- Core SPM test edilebilir (664 test).
- Protocol tabanlı mock (ToggAPIClient, BLEService).
- Guard mekanizmaları (ProximityCycleGuard, AutoUnlockReverifyPolicy).
- Diagnostic logging (BLEDiagnosticReport, WatchDiagnostics).

## İyileştirme alanları

- View-ViewModel sınırları netleştirilmeli.
- Modül bağımlılık kuralları dokümante edilmeli.
- ADR kayıtları eksik.
- Architecture fitness functions yok.

## Mimari kalite skoru

Değerlendirme henüz yapılmadı. mobile-architect ASSESS modu ile hesaplanacak.