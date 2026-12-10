# Özellik önceliklendirmesi

**Tarih:** 25.11.2026  
**Yöntem:** MoSCoW + Impact/Effort

## MoSCoW

### Must (P0)
- IMP-PRX-01 — Yakınlık döngüsü guard kalıcılığı
- IMP-PRX-02 — Geçersiz kalibrasyon gerekçesi görünür

### Should (P1)
- FD-WCH-01 — iPhone'da saat kurulum ve eşitleme durumu
- FD-DIAG-01 — Cihaz içi tanı özeti
- IMP-PRX-03 — ProximityCycleGuard kalıcılığı

### Could (P2)
- FD-SIRI-01 — Son komut sonucu salt okunur App Intent
- FD-LA-01 — Live Activity (POC)

### Won't (P3 / desteklenmez)
- REJ-BG-01 — Arka planda kapı komutu
- REJ-FGS-01 — Android ön plan servisi taşıma
- REJ-QUEUE-01 — Komut kuyruğu ve retry
- REJ-LLM-01 — LLM ile komut
- REJ-WIDGET-01 — Widget/complication komutu
- REJ-CAR-01 — CarPlay
- REJ-OFFLINE-01 — Çevrimdışı komut kuyruğu

## Impact / Effort matrisi

| ID | Impact | Effort | Sınıf |
|---|---|---|---|
| IMP-PRX-02 | Yüksek | XS | Quick Win |
| IMP-PRX-01 | Yüksek | S | Quick Win |
| FD-WCH-01 | Orta | S | Quick Win |
| FD-DIAG-01 | Orta | S | Quick Win |
| IMP-PRX-03 | Orta | S | Quick Win |
| FD-SIRI-01 | Orta | S | Short-Term |
| FD-LA-01 | Orta | M | Mid-Term (POC) |

## Quick Wins (yüksek değer, düşük maliyet)

1. IMP-PRX-02 — Geçersiz kalibrasyon gerekçesi sürekli yazılsın
2. IMP-PRX-01 — Guard kalıcılığı
3. FD-WCH-01 — Saat kurulum durumu
4. FD-DIAG-01 — Tanı özeti
5. IMP-PRX-03 — Guard UserDefaults'a yaz

## Yüksek değer, düşük maliyet özeti

IMP-PRX-02: XS efor, 3 iş değeri, 5 teknik uygulanabilirlik.  
IMP-PRX-01: S efor, 4 iş değeri, 4 teknik uygulanabilirlik.  
FD-WCH-01: S efor, 4 iş değeri, 5 teknik uygulanabilirlik.  
FD-DIAG-01: S efor, 3 iş değeri, 4 teknik uygulanabilirlik.  
IMP-PRX-03: S efor, 3 iş değeri, 4 teknik uygulanabilirlik.
