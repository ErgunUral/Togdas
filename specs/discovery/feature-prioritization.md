# Özellik önceliklendirme (discovery)

**Tarih:** 25.11.2026

## MoSCoW

### Must (P0)
- IMP-PRX-02 — Geçersiz kalibrasyon gerekçesi görünür
- IMP-PRX-01 — Yakınlık döngüsü guard kalıcılığı

### Should (P1)
- FD-WCH-01 — Saat kurulum durumu
- FD-DIAG-01 — Cihaz içi tanı özeti
- IMP-PRX-03 — ProximityCycleGuard kalıcılığı
- FD-SIRI-01 — Son komut salt okunur intent

### Could (P2)
- FD-LA-01 — Live Activity (POC)
- FD-FOCUS-01 — Sürüş odağı (POC)
- NF-01 — Araç kullanım geçmişi
- NF-11 — Şarj maliyeti hesaplama
- NF-16 — Park süresi hatırlatıcısı
- NF-28 — Şarj tamamlanma bildirimi
- NF-45 — Biyometrik doğrulama

### Won't (P3 / desteklenmez)
- REJ-BG-01 — Arka planda kapı komutu
- REJ-FGS-01 — Android ProximityService taşıma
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
| NF-11 | Orta | S | Short-Term |
| NF-16 | Orta | S | Short-Term |
| NF-28 | Orta | S | Short-Term |
| NF-45 | Orta | S | Short-Term |
| NF-01 | Yüksek | M | Mid-Term |
| NF-12 | Orta | M | Mid-Term |
| NF-39 | Orta | M | Mid-Term |
| NF-42 | Orta | M | Mid-Term |
| FD-LA-01 | Orta | M | Mid-Term (POC) |
| NF-09 | Düşük | M | Long-Term |
| NF-10 | Düşük | M | Long-Term |
| NF-14 | Düşük | M | Long-Term |
| NF-44 | Düşük | S | Long-Term |

## Quick Wins (yüksek değer, düşük maliyet)

1. IMP-PRX-02 — Geçersiz kalibrasyon gerekçesi görünür (XS)
2. IMP-PRX-01 — Yakınlık döngüsü guard kalıcılığı (S)
3. FD-WCH-01 — Saat kurulum durumu (S)
4. FD-DIAG-01 — Cihaz içi tanı özeti (S)
5. IMP-PRX-03 — ProximityCycleGuard kalıcılığı (S)

## En değerli 20 yeni özellik

feature-scoring.md'de listelenen ilk 20 özellik.

## İlk geliştirilmesi önerilen 10 özellik

feature-scoring.md'de listelenen ilk 10 özellik.

## Düşük eforlu, yüksek değerli özellikler

feature-scoring.md'de listelenen 10 özellik.