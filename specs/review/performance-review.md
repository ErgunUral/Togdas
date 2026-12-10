# Performance Review

**Tarih:** 25.11.2026

## Performans bulguları

| ID | Dosya | Bulgu | Öneri |
|---|---|---|---|
| PERF-01 | App/DashboardView+Body.swift | `BLEDiagnosticStore.load()` her render'da çağrılıyor | Cache önerilebilir |
| PERF-02 | App/ProximityViewModel.swift | `cycleGuardStore.save` her mutation'da | Debounce önerilebilir |

## Öneriler

- PERF-01: `@State` ile cache'le.
- PERF-02: Dirty flag ile gereksiz yazmayı engelle.