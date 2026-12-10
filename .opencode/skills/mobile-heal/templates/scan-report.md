# Scan Report

**Tarih:** YYYY-MM-DD  
**Kapsam:** Proje tamamı / belirli modül  
**Mod:** SCAN

## Özet

| Metrik | Değer |
|---|---:|
| Taranan dosya | N |
| Analiz edilen modül | N |
| Tespit edilen hata | N |
| CRITICAL | N |
| HIGH | N |
| MEDIUM | N |
| LOW | N |
| INFO | N |

## Bulgular

| HEAL-ID | Kategori | Severity | Platform | Dosya | Başlık | Durum |
|---|---|---|---|---|---|---|
| HEAL-YYYYMMDD-001 | Build | HIGH | iOS | path/to/file.swift | Hata başlığı | DETECTED |

## Modül bazlı dağılım

| Modül | Hata sayısı | En yüksek severity |
|---|---:|---|
| Core | N | HIGH |
| App | N | MEDIUM |
| Watch | N | LOW |
| Widget | N | INFO |

## Açık riskler

- Risk 1
- Risk 2

## Sonraki adımlar

1. DIAGNOSE modu ile kök neden analizi yap.
2. HEAL modu ile düşük riskli hataları düzelt.
3. Build ve test doğrulaması yap.