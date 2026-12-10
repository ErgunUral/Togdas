# Teknik borç

**Tarih:** 25.11.2026

## Teknik borç listesi

| ID | Kategori | Açıklama | Severity | Efor | Öneri |
|---|---|---|---|---|---|
| TECH-DEBT-01 | Architecture Debt | View-ViewModel sınırları net değil | P2 | M | View model sınırlarını netleştir |
| TECH-DEBT-02 | Code Debt | `@unchecked Sendable` kullanımı | P3 | L | Tam actor izolasyonu |
| TECH-DEBT-03 | Test Debt | Xcode UI test kapsamı düşük | P2 | M | Test generator ile genişlet |
| TECH-DEBT-04 | Documentation Debt | ADR kayıtları eksik | P2 | S | ADR kayıtları oluştur |
| TECH-DEBT-05 | Dependency Debt | pbxproj duplicate build file uyarıları | P3 | S | Pre-existing |
| TECH-DEBT-06 | Observability Debt | Saat kurulum durumu UI'da yok | P2 | S | watchSyncStatusCard eklendi |

## Öncelikli borçlar

1. ADR kayıtları oluştur (TECH-DEBT-04).
2. Modül bağımlılık kurallarını dokümante et (TECH-DEBT-01).
3. Architecture fitness functions ekle (TECH-DEBT-02).

## Önerilen plan

1. ADR-0001: Modüler mimari.
2. Modül bağımlılık diyagramı.
3. Fitness function testleri.