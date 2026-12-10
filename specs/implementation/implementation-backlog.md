# Implementation Backlog

**Tarih:** 25.11.2026

## Tamamlanan

| Feature ID | Ad | Durum |
|---|---|---|
| IMP-PRX-02 | Geçersiz kalibrasyon gerekçesi görünür | READY_FOR_QA |
| IMP-PRX-01 | Yakınlık döngüsü guard kalıcılığı | READY_FOR_QA |
| IMP-PRX-03 | ProximityCycleGuard kalıcılığı | READY_FOR_QA |
| FD-WCH-01 | Saat kurulum durumu | READY_FOR_QA |
| FD-DIAG-01 | Cihaz içi tanı özeti | READY_FOR_QA |
| FD-SIRI-01 | Son komut salt okunur intent | READY_FOR_QA |

## Kalan backlog

| Feature ID | Ad | Durum | Neden |
|---|---|---|---|
| FD-LA-01 | Live Activity | POC_REQUIRED | ActivityKit entitlement |
| FD-FOCUS-01 | Sürüş odağı | POC_REQUIRED | FocusFilterIntent |
| IMP-PRX-01 tam | Guard kalıcılığı tam uygulama | READY | Test edilmeli |
| NF-11 | Şarj maliyeti hesaplama | READY | Mevcut altyapı |
| NF-16 | Park süresi hatırlatıcısı | READY | Mevcut altyapı |
| NF-28 | Şarj tamamlanma bildirimi | READY | Mevcut altyapı |
| NF-45 | Biyometrik doğrulama | READY | Mevcut altyapı |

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