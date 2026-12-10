# Raporlama standartları

## HEAL-ID

Format: `HEAL-YYYYMMDD-NNN` (örn: `HEAL-20261125-001`)

## Rapor dosyaları

| Dosya | İçerik |
|---|---|
| `specs/healing/scan-report.md` | Tarama sonuçları |
| `specs/healing/bug-catalog.md` | Hata kataloğu |
| `specs/healing/root-cause-analysis.md` | Kök neden analizi |
| `specs/healing/healing-plan.md` | Düzeltme planı |
| `specs/healing/healing-report.md` | Düzeltme raporu |
| `specs/healing/build-validation.md` | Build doğrulama |
| `specs/healing/test-validation.md` | Test doğrulama |
| `specs/healing/regression-report.md` | Regresyon raporu |
| `specs/healing/security-report.md` | Güvenlik raporu |
| `specs/healing/performance-report.md` | Performans raporu |
| `specs/healing/rollback-log.md` | Geri alma logu |
| `specs/healing/known-issues.md` | Bilinen sorunlar |
| `specs/healing/healing-history.md` | Healing geçmişi |
| `specs/traceability.md` | İzlenebilirlik |

## Rapor formatı

### scan-report.md

```markdown
# Scan Report

**Tarih:** YYYY-MM-DD
**Kapsam:** Proje tamamı / belirli modül

## Özet
- Taranan dosya: N
- Analiz edilen modül: N
- Tespit edilen hata: N
- CRITICAL: N, HIGH: N, MEDIUM: N, LOW: N, INFO: N

## Bulgular
| HEAL-ID | Kategori | Severity | Dosya | Başlık |
|---|---|---|---|---|
```

### bug-catalog.md

```markdown
# Bug Catalog

## HEAL-20261125-001
- **Title:** Hata başlığı
- **Category:** Build / Runtime / ...
- **Severity:** CRITICAL / HIGH / ...
- **Platform:** iOS / watchOS
- **File:** path/to/file.swift
- **Status:** DETECTED / DIAGNOSED / HEALED / BLOCKED
- **Root Cause:** Kök neden
- **Proposed Fix:** Önerilen düzeltme
```

### healing-report.md

```markdown
# Healing Report

**Tarih:** YYYY-MM-DD

## Özet
- Toplam hata: N
- Otomatik düzeltilen: N
- Onay gerektiren: N
- Başarısız: N
- Geri alınan: N

## Düzeltmeler
| HEAL-ID | Dosya | Değişiklik | Build | Test | Regresyon |
|---|---|---|---|---|---|

## Açık riskler
- ...

## Sonraki adımlar
- ...
```

## İzlenebilirlik

Her HEAL-ID için:

```
Requirement → Feature → Issue → Root Cause → Source Change → Test Result
```

`specs/traceability.md`'ye HEAL-ID ekle.

## Raporlama kuralları

- Gizli bilgileri raporlara ekleme.
- Test sonuçlarını uydurma.
- Build sonuçlarını uydurma.
- Çalıştırılmamış testleri başarılı olarak raporlama.
- Gerçek araç kontrol komutu ile test yapma.
- Mevcut kullanıcı değişikliklerini ezme.
- Raporları Türkçe yaz.