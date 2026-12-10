# Mimari değerlendirme

## Değerlendirme kriterleri

| Kriter | Ağırlık | Açıklama |
|---|---:|---|
| Architecture consistency | %15 | Mimari kuralların tutarlı uygulanması |
| Modularity | %10 | Modül sınırları ve bağımlılık kuralları |
| Maintainability | %10 | Kod okunabilirliği, bakım maliyeti |
| Testability | %15 | Test edilebilirlik, mock/stub desteği |
| Security | %20 | Güvenlik guard'ları, PII koruması |
| Performance | %10 | Launch, render, memory, battery |
| Reliability | %10 | Hata yönetimi, kurtarma, retry |
| Observability | %5 | Logging, diagnostics, crash reporting |
| Documentation | %5 | Mimari dokümanlar, ADR |

## Puanlama

Her kriter için 0–10 arasında kanıta dayalı puan.

Toplam ağırlıklı skor: Σ (puan × ağırlık) / 100

## Değerlendirme adımları

1. **Kaynak kod incele** — Modül yapısı, bağımlılık yönü, katman sınırları.
2. **Test altyapısı** — Test sayısı, coverage, izolasyon.
3. **Güvenlik** — Guard mekanizmaları, PII koruması, Keychain.
4. **Performans** — Launch time, memory, battery.
5. **Güvenilirlik** — Error handling, retry, recovery.
6. **Gözlemlenebilirlik** — Logging, diagnostics, crash reporting.
7. **Dokümantasyon** — Mimari dokümanlar, ADR, traceability.

## Doğrulanamayan kriterler

Ölçüm yapılamayan kriterleri N/A olarak işaretle. Değerlendirme kapsamını ayrıca raporla.

Keyfi puanlarla doldurma. Her puanın gerekçesini, kaynak kod kanıtlarını ve değerlendirme sınırlamalarını belirt.

## Mimari bulgu formatı

Her bulgu için:

- Architecture Issue ID (ARCH-NNNN)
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

## Teknik borç grupları

- Architecture Debt
- Code Debt
- Test Debt
- Security Debt
- Performance Debt
- Documentation Debt
- Dependency Debt
- Infrastructure Debt
- Observability Debt

## Mimari kalite skoru raporu

```markdown
# Architecture Quality Score

**Tarih:** YYYY-MM-DD

## Kriter puanları

| Kriter | Ağırlık | Puan | Kanıt |
|---|---:|---:|---|
| Architecture consistency | %15 | X/10 | Açıklama |
| ... | ... | ... | ... |

## Toplam skor: XX/100

## Değerlendirme kapsamı
- Analiz edilen modül: N
- Analiz edilen dosya: N
- N/A kriterler: N

## Açık riskler
- ...
```