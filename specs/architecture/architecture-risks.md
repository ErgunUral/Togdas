# Mimari riskler

**Tarih:** 25.11.2026

## Risk matrisi

| Risk ID | Risk | Etki | Olasılık | Risk Seviyesi | Azaltım |
|---|---|---|---|---|---|
| ARCH-RISK-01 | View-ViewModel sınırları net değil | Orta | Orta | Orta | View model sınırlarını netleştir |
| ARCH-RISK-02 | Modül bağımlılık kuralları dokümante edilmemiş | Düşük | Yüksek | Düşük | Dependency map oluştur |
| ARCH-RISK-03 | ADR kayıtları eksik | Orta | Yüksek | Orta | ADR kayıtları oluştur |
| ARCH-RISK-04 | Architecture fitness functions yok | Orta | Yüksek | Orta | Fitness function ekle |
| ARCH-RISK-05 | pbxproj duplicate build file uyarıları | Düşük | Yüksek | Düşük | Pre-existing, build engellemiyor |
| ARCH-RISK-06 | Guard kalıcılığı eksik | Orta | Orta | Orta | ProximityCycleGuardStore eklendi |
| ARCH-RISK-07 | Saat kurulum durumu UI'da yok | Düşük | Orta | Düşük | watchSyncStatusCard eklendi |

## Öneriler

1. ADR kayıtları oluştur.
2. Modül bağımlılık kurallarını dokümante et.
3. Architecture fitness functions ekle.
4. View-ViewModel sınırlarını netleştir.