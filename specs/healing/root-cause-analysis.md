# Root Cause Analysis

**Tarih:** 25.11.2026

## Durum

Self-healing çalıştırılmadı. Açık CRITICAL veya HIGH bulgu bulunmamaktadır.

## Düşük riskli iyileştirmeler

| HEAL-ID | Root Cause | Proposed Fix | Risk |
|---|---|---|---|
| HEAL-20261125-001 | Debounce yok | Dirty flag ekle | Düşük |
| HEAL-20261125-002 | Cache yok | @State cache ekle | Düşük |
| HEAL-20261125-003 | Layout spacing | Spacing kontrolü | Düşük |