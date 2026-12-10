# watchOS özellik keşfi

**Tarih:** 25.11.2026

## Mevcut watchOS yetenekleri

| Yetenek | Durum | Not |
|---|---|---|
| Watch app | Mevcut | Snapshot, komut isteği, complication |
| Complication (4 aile) | Mevcut | rectangular, circular, inline, corner |
| Smart Stack | [RESEARCH-REQUIRED] | iOS 17+ |
| Haptic Feedback | Mevcut | kilit/aç için farklı desenler |
| Saat bildirim yönetimi | Mevcut | bildirim izni, arka plan ses |
| Bağlantı ve yakınlık deneyimi | Mevcut | reachable/unreachable, snapshot |
| Apple Watch'a özgü UX | Mevcut | hero card, metrik grid, aksiyon alanı |

## Yeni watchOS özellikleri

### 1. Saat kurulum durumu
- **Açıklama:** iPhone'da saat kurulum/eşitleme durumu göster
- **Değer:** Orta
- **Efor:** S
- **Platform:** iOS

### 2. Saat komut geçmişi
- **Açıklama:** Son komutlar saatte gösterilsin
- **Değer:** Düşük
- **Efor:** S
- **Platform:** watchOS

### 3. Saat haptic feedback özelleştirme
- **Açıklama:** Kilit/aç için farklı haptic desenleri
- **Değer:** Düşük
- **Efor:** S
- **Platform:** watchOS

### 4. Saat Smart Stack widget
- **Açıklama:** Smart Stack'a Toqdas widget ekle
- **Değer:** Orta
- **Efor:** M
- **Platform:** watchOS

### 5. Saat Action Button desteği
- **Açıklama:** iPhone 15 Pro+ Action Button ile kilitle/aç
- **Değer:** Orta
- **Efor:** M
- **Platform:** iOS

### 6. Saat komut geçmişi (detay)
- **Açıklama:** Son 5 komut ve doğrulama durumu
- **Değer:** Düşük
- **Efor:** S
- **Platform:** watchOS

### 7. Saat batarya trendi
- **Açıklama:** 7 günlük 12V trendi saatte göster
- **Değer:** Düşük
- **Efor:** M
- **Platform:** watchOS

### 8. Saat şarj hedefi
- **Açıklama:** Şarj hedefi saatte göster
- **Değer:** Orta
- **Efor:** S
- **Platform:** watchOS

### 9. Saat kilit doğrulama
- **Açıklama:** Kilit doğrulama durumu saatte göster
- **Değer:** Düşük
- **Efor:** S
- **Platform:** watchOS

### 10. Saat proximity otomasyon anahtarı
- **Açıklama:** Saatten yakınlık otomasyonunu aç/kapat
- **Değer:** Orta
- **Efor:** M
- **Platform:** watchOS (mevcut)

## Apple Watch'a özgü kullanıcı deneyimleri

- Hero durum kartı (mevcut)
- Metrik grid (mevcut)
- Aksiyon düğmeleri (mevcut)
- Durum bandı (mevcut)
- Son güncelleme satırı (mevcut)
- Yakınlık otomasyonu bölümü (mevcut)
- Ses/bildirim ayarları (mevcut)

## Eksikler

- Live Activity (ActivityKit) [POC-GEREKLİ]
- StandBy widget [POC-GEREKLİ]
- Control Center Controls [POC-GEREKLİ]