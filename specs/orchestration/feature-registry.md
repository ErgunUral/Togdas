# Feature registry

**Tarih:** 25.11.2026

## Tamamlanan özellikler (6)

| Feature ID | Ad | Durum | Dosyalar |
|---|---|---|---|
| IMP-PRX-02 | Geçersiz kalibrasyon gerekçesi görünür | READY_FOR_QA | App/DashboardView+Bluetooth.swift |
| IMP-PRX-01 | Yakınlık döngüsü guard kalıcılığı | READY_FOR_QA | Core/ProximityCycleGuard.swift, App/ProximityViewModel.swift |
| IMP-PRX-03 | ProximityCycleGuard kalıcılığı | READY_FOR_QA | Core/ProximityCycleGuardStore.swift, App/ProximityViewModel.swift |
| FD-WCH-01 | Saat kurulum durumu | READY_FOR_QA | App/DashboardView+Body.swift |
| FD-DIAG-01 | Cihaz içi tanı özeti | READY_FOR_QA | App/DashboardView+Body.swift |
| FD-SIRI-01 | Son komut salt okunur intent | READY_FOR_QA | App/ReadOnlyIntents.swift, App/CarShortcuts.swift |

## Kalan backlog

| Feature ID | Ad | Durum |
|---|---|---|
| NF-11 | Şarj maliyeti hesaplama | READY |
| NF-16 | Park süresi hatırlatıcısı | READY |
| NF-28 | Şarj tamamlanma bildirimi | READY |
| NF-45 | Biyometrik doğrulama | READY |
| FD-LA-01 | Live Activity | POC_REQUIRED |
| FD-FOCUS-01 | Sürüş odağı | POC_REQUIRED |

## Engellenen

| Feature ID | Ad | Neden |
|---|---|---|
| REJ-BG-01 | Arka planda kapı komutu | Platform kısıtı |
| REJ-FGS-01 | Android ProximityService taşıma | Platform kısıtı |
| REJ-QUEUE-01 | Komut kuyruğu ve retry | İnvariant |
| REJ-LLM-01 | LLM ile komut | Ses kümesi kapalı |
| REJ-WIDGET-01 | Widget/complication komutu | Salt okunur invariant |
| REJ-CAR-01 | CarPlay | Entitlement yok |
| REJ-OFFLINE-01 | Çevrimdışı komut kuyruğu | İnvariant |
