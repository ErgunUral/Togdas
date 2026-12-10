# Healing Plan

**Tarih:** YYYY-MM-DD  
**Mod:** HEAL / AUTO-HEAL / FULL-HEAL

## Özet

| Metrik | Değer |
|---|---:|
| Toplam hata | N |
| Otomatik düzeltilen | N |
| Onay gerektiren | N |
| Başarısız | N |

## Düzeltme sırası

| Sıra | HEAL-ID | Severity | Dosya | Değişiklik | Onay |
|---:|---|---|---|---|---|
| 1 | HEAL-YYYYMMDD-001 | CRITICAL | path/to/file.swift | Açıklama | Hayır |
| 2 | HEAL-YYYYMMDD-002 | HIGH | path/to/file.swift | Açıklama | Evet [APPROVAL-REQUIRED] |

## Düzeltme detayları

### HEAL-YYYYMMDD-001

- **Dosya:** path/to/file.swift
- **Değişiklik:** Ne değişecek
- **Risk:** Düşük / Orta / Yüksek
- **Onay:** Gerekli / Gerekli değil
- **Doğrulama:** Build + Test + Regresyon

## Onay gerektiren değişiklikler

| HEAL-ID | Değişiklik | Neden onay gerekli |
|---|---|---|
| HEAL-YYYYMMDD-002 | Mimari değişiklik | İş kuralı değişikliği |

## Geri alma planı

Her düzeltme için geri alma komutu:

```bash
git checkout -- path/to/file.swift
```

## Doğrulama planı

1. Build çalıştır.
2. İlgili testleri çalıştır.
3. Regresyon testlerini çalıştır.
4. Sonuçları raporla.