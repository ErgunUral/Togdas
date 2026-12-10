# Güvenlik risk analizi

**Tarih:** 25.11.2026

## Özellik bazlı güvenlik riskleri

### IMP-PRX-02 — Geçersiz kalibrasyon gerekçesi görünür
- **Güvenlik riski:** Düşük.
- **Açıklama:** UI'da gerekçe gösterimi. Güvenlik mekanizması değişmez.

### IMP-PRX-01 — Yakınlık döngüsü guard kalıcılığı
- **Güvenlik riski:** Düşük.
- **Açıklama:** Guard kalıcılığı. Mevcut guard kuralları korunur.

### FD-WCH-01 — Saat kurulum durumu
- **Güvenlik riski:** Düşük.
- **Açıklama:** Yerel UserDefaults okuma. PII yok.

### FD-DIAG-01 — Cihaz içi tanı özeti
- **Güvenlik riski:** Orta.
- **Açıklama:** Tanı olaylarını okunabilir metin olarak göster. VIN/PII filtrelenmeli.

### FD-SIRI-01 — Son komut salt okunur intent
- **Güvenlik riski:** Düşük.
- **Açıklama:** Salt okunur intent. Komut göndermez.

### FD-LA-01 — Live Activity
- **Güvenlik riski:** Orta.
- **Açıklama:** Lock screen'de araç durumu gösterimi. PII gösterilmemeli.

### NF-45 — Biyometrik doğrulama
- **Güvenlik riski:** Düşük.
- **Açıklama:** Face ID ile komut onayı. Mevcut onay kapısına ek.

### NF-48 — Hassas veri koruma
- **Güvenlik riski:** Düşük.
- **Açıklama:** Fotoğraf şifreleme. Yerel depolama.

## Genel güvenlik kuralları

- Yapay zekâ özelliklerinin doğrudan araç kontrol komutu üretmesini önerme.
- Güvenlik kontrollerini zayıflatacak özellikler önerme.
- Kullanıcı gizliliğini ihlal edecek özellikler önerme.
- Arka planda araç kontrol komutu gönderilmesini önerme.
- Android Foreground Service mekanizmasını iOS'a taşımaya çalışma.
- Gerçek araç üzerinde kontrol komutu çalıştırma.
- Widget, Siri, Shortcuts ve WatchConnectivity üzerinden güvenlik mekanizmalarını atlama.

## Güvenlik risk matrisi

| Risk ID | Risk | Etki | Olasılık | Azaltım |
|---|---|---|---|---|
| R-SEC-01 | Tanı özetinde PII sızıntısı | Orta | Düşük | VIN/token filtrele |
| R-SEC-02 | Live Activity'de PII gösterimi | Orta | Orta | PII gösterme |
| R-SEC-03 | Guard kalıcılığında yanlış kanıt | Orta | Düşük | Birim test |
| R-SEC-04 | Biyometrik bypass | Yüksek | Düşük | Face ID + onay kapısı |

## Güvenlik onay gerektiren özellikler

- FD-LA-01: Live Activity (PII gösterimi riski)
- NF-45: Biyometrik doğrulama (onay kapısı değişikliği)