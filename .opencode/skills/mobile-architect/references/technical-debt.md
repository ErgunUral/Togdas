# Teknik borç yönetimi

## Teknik borç grupları

- **Architecture Debt:** Mimari tasarım sorunları.
- **Code Debt:** Kod kalitesi sorunları.
- **Test Debt:** Test eksiklikleri.
- **Security Debt:** Güvenlik açıkları.
- **Performance Debt:** Performans sorunları.
- **Documentation Debt:** Dokümantasyon eksiklikleri.
- **Dependency Debt:** Bağımlılık sorunları.
- **Infrastructure Debt:** Altyapı sorunları.
- **Observability Debt:** Gözlemlenebilirlik eksiklikleri.

## Teknik borç analizi

Her teknik borç için:

- Architecture Issue ID
- Issue Title
- Category
- Description
- Affected Components
- Source Evidence
- Severity (P0/P1/P2/P3)
- Business Impact
- Technical Impact
- Security Impact
- Regression Risk
- Estimated Effort
- Proposed Solution
- Alternative Solution
- Dependencies
- Migration Requirement
- Priority
- Status

## Önceliklendirme

- **P0:** Kritik güvenlik veya sistem güvenilirliği riski.
- **P1:** Yüksek kullanıcı veya sistem etkisi.
- **P2:** Orta seviyeli teknik iyileştirme.
- **P3:** Düşük öncelikli optimizasyon.

## Toqdas teknik borçları

| ID | Kategori | Açıklama | Severity | Efor |
|---|---|---|---|---|
| TECH-DEBT-01 | Architecture Debt | View-ViewModel sınırları net değil | P2 | M |
| TECH-DEBT-02 | Code Debt | `@unchecked Sendable` kullanımı | P3 | L |
| TECH-DEBT-03 | Test Debt | Xcode UI test kapsamı düşük | P2 | M |
| TECH-DEBT-04 | Documentation Debt | ADR kayıtları eksik | P2 | S |
| TECH-DEBT-05 | Dependency Debt | pbxproj duplicate build file uyarıları | P3 | S |
| TECH-DEBT-06 | Observability Debt | Saat kurulum durumu UI'da yok | P2 | S |

## Teknik borç raporu

```markdown
# Technical Debt Report

**Tarih:** YYYY-MM-DD

## Özet
- Toplam teknik borç: N
- P0: N, P1: N, P2: N, P3: N

## Borç listesi

| ID | Kategori | Açıklama | Severity | Efor | Öneri |
|---|---|---|---|---|---|

## Öncelikli borçlar
- ...

## Önerilen plan
- ...
```