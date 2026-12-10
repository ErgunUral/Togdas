# Yapay zekâ özellik keşfi

**Tarih:** 25.11.2026

## Yapay zekâ özellikler

### 1. Kullanım alışkanlıkları analizi
- **Açıklama:** Sürüş/şarj alışkanlıkları raporu
- **Değer:** Orta
- **Efor:** M
- **Güvenlik:** Komut üretmez, yalnız analiz

### 2. Enerji tüketimi tahmini
- **Açıklama:** Gelecek sürüş için tahmini tüketim
- **Değer:** Düşük
- **Efor:** M
- **Güvenlik:** Komut üretmez, yalnız tahmin

### 3. Anomali tespiti
- **Açıklama:** Normal dışı enerji tüketimi uyarı
- **Değer:** Düşük
- **Efor:** M
- **Güvenlik:** Komut üretmez, yalnız uyarı

### 4. Akıllı hatırlatıcılar
- **Açıklama:** Kullanım alışkanlıklarına dayalı hatırlatıcı
- **Değer:** Düşük
- **Efor:** M
- **Güvenlik:** Komut üretmez, yalnız hatırlatıcı

### 5. Doğal dil bilgi sorgulama
- **Açıklama:** "Aracım ne zaman şarj edildi?"
- **Değer:** Düşük
- **Efor:** L
- **Güvenlik:** Kapalı komut kümesi; LLM komut yürütmez

### 6. Araç kullanım özeti
- **Açıklama:** Haftalık/aylık özet raporu
- **Değer:** Düşük
- **Efor:** M
- **Güvenlik:** Komut üretmez, yalnız özet

## Yapay zekâ güvenlik kuralları

- Yapay zekâ özelliklerinin doğrudan araç kontrol komutu üretmesini önerme.
- Güvenlik kontrollerini atlamasını önerme.
- LLM komut yürütmez (mevcut invariant).
- `requiresOnDeviceRecognition` (mevcut invariant).
- Kayıt saklanmaz (mevcut invariant).

## Cihaz üzerinde çalışan yapay zekâ

- Kapalı komut kümesi (mevcut).
- Cihaz içi tanıma (mevcut).
- Anomali tespiti (yeni).
- Kullanım alışkanlıkları analizi (yeni).
- Doğal dil bilgi sorgulama (yeni, kapalı küme).

## [POC-GEREKLİ]

- Doğal dil bilgi sorgulama: cihaz içi NLP modeli gerekli.
- Anomali tespiti: eşik değerleri ve model gerekli.
- Enerji tüketimi tahmini: geçmiş veri analizi gerekli.