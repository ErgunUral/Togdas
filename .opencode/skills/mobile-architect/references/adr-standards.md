# ADR standartları

## ADR formatı

```markdown
# ADR-NNNN: Kısa başlık

**Tarih:** YYYY-MM-DD
**Durum:** PROPOSED / ACCEPTED / REJECTED / DEPRECATED / SUPERSEDED / EXPERIMENTAL
**Bağlam:** Neden bu karar gerekli?

## Problem
Çözülmesi gereken problem.

## Kısıtlar
- Kısıt 1
- Kısıt 2

## Karar sürücüleri
- Sürücü 1
- Sürücü 2

## Değerlendirilen alternatifler
1. Alternatif A: avantaj/dezavantaj
2. Alternatif B: avantaj/dezavantaj

## Seçilen karar
Seçilen çözüm.

## Gerekçe
Neden bu çözüm seçildi.

## Avantajlar
- Avantaj 1
- Avantaj 2

## Dezavantajlar
- Dezavantaj 1
- Dezavantaj 2

## Güvenlik etkisi
Güvenlik üzerindeki etki.

## Performans etkisi
Performans üzerindeki etki.

## Test edilebilirlik etkisi
Test edilebilirlik üzerindeki etki.

## Migration etkisi
Migration üzerindeki etki.

## Sonuçlar
Bu kararın sonuçları.

## Doğrulama kriterleri
- Kriter 1
- Kriter 2

## İlgili feature ID'ler
- F-XXX-01

## İlgili gereksinimler
- US-XXX-001

## Superseded ADR
- ADR-NNNN (varsa)

## Review tarihi
YYYY-MM-DD
```

## ADR durumları

- **PROPOSED:** Önerildi, onay bekliyor.
- **ACCEPTED:** Onaylandı, uygulanacak.
- **REJECTED:** Reddedildi.
- **DEPRECATED:** Artık kullanılmıyor.
- **SUPERSEDED:** Başka bir ADR ile değiştirildi.
- **EXPERIMENTAL:** Deneme amaçlı.

## ADR dosya adı

`specs/architecture/adr/ADR-NNNN-short-title.md`

Örnek: `ADR-0001-modular-architecture.md`

## ADR kuralları

- Kullanıcı veya proje tarafından onaylanmamış kararları ACCEPTED olarak işaretleme.
- Her önemli mimari karar için ADR oluştur.
- ADR'leri git'te takip et.
- Superseded ADR'ları referans ver.
- Review tarihini belirle.