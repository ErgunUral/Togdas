# Healing Report

**Tarih:** YYYY-MM-DD  
**Mod:** HEAL / AUTO-HEAL / FULL-HEAL

## Özet

| Metrik | Değer |
|---|---:|
| Toplam hata | N |
| Otomatik düzeltilen | N |
| Onay gerektiren | N |
| Başarısız | N |
| Geri alınan | N |

## Düzeltmeler

| HEAL-ID | Dosya | Değişiklik | Build | Test | Regresyon | Durum |
|---|---|---|---|---|---|---|
| HEAL-YYYYMMDD-001 | path/to/file.swift | Açıklama | ✅ | ✅ | ✅ | HEALED |
| HEAL-YYYYMMDD-002 | path/to/file.swift | Açıklama | ✅ | ❌ | — | BLOCKED |

## Güncellenen kaynak dosyaları

- path/to/file1.swift
- path/to/file2.swift

## Build sonuçları

| Target | Sonuç |
|---|---|
| Toqdas | BUILD SUCCEEDED |
| ToqdasWatch | BUILD SUCCEEDED |
| ToqdasWidget | BUILD SUCCEEDED |

## Test sonuçları

| Suite | Sonuç |
|---|---|
| SPM (swift test) | N/N passed |
| ToqdasTests | N/N passed |
| ToqdasUITests | Not Run |

## Regresyon sonuçları

- Etkilenen testler: N
- Geçen: N
- Başarısız: N

## Güvenlik bulguları

- Güvenlik açığı: N
- Gizli bilgi sızıntısı: N

## Performans bulguları

- Memory leak: N
- CPU overuse: N
- Battery consumption: N

## Açık riskler

- Risk 1
- Risk 2

## Engellenen işlemler

- İşlem 1 (neden)

## Sonraki önerilen adımlar

1. Adım 1
2. Adım 2
3. Adım 3