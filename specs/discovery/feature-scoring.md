# Özellik puanlama

**Tarih:** 25.11.2026

## Puanlama yöntemi

Her özellik için 1–10 arasında:
- Kullanıcı değeri
- Yenilikçilik
- Rekabet avantajı
- Kullanım sıklığı
- Kullanıcı deneyimi
- Teknik uygulanabilirlik

Geliştirme eforu: XS, S, M, L, XL.

## En değerli 20 özellik

| Sıra | ID | Özellik | Kullanıcı değeri | Yenilikçilik | Rekabet avantajı | Kullanım sıklığı | UX | Teknik | Efor |
|---:|---|---|---:|---:|---:|---:|---:|---:|---|
| 1 | IMP-PRX-02 | Geçersiz kalibrasyon gerekçesi görünür | 7 | 5 | 4 | 6 | 8 | 9 | XS |
| 2 | IMP-PRX-01 | Yakınlık döngüsü guard kalıcılığı | 8 | 6 | 5 | 7 | 7 | 8 | S |
| 3 | FD-WCH-01 | Saat kurulum durumu | 7 | 5 | 4 | 6 | 8 | 9 | S |
| 4 | FD-DIAG-01 | Cihaz içi tanı özeti | 6 | 5 | 4 | 5 | 7 | 8 | S |
| 5 | IMP-PRX-03 | ProximityCycleGuard kalıcılığı | 6 | 5 | 4 | 6 | 6 | 8 | S |
| 6 | FD-SIRI-01 | Son komut salt okunur intent | 5 | 4 | 3 | 4 | 6 | 9 | S |
| 7 | FD-LA-01 | Live Activity | 6 | 7 | 5 | 5 | 7 | 5 | M |
| 8 | NF-01 | Araç kullanım geçmişi | 7 | 5 | 4 | 6 | 7 | 6 | M |
| 9 | NF-11 | Şarj maliyeti hesaplama | 6 | 4 | 3 | 5 | 6 | 7 | S |
| 10 | NF-16 | Park süresi hatırlatıcısı | 6 | 4 | 3 | 5 | 6 | 7 | S |
| 11 | NF-21 | Live Activity (şarj) | 6 | 7 | 5 | 5 | 7 | 5 | M |
| 12 | NF-26 | Control Center Controls | 6 | 7 | 5 | 5 | 7 | 4 | M |
| 13 | NF-28 | Şarj tamamlanma bildirimi | 6 | 4 | 3 | 5 | 6 | 8 | S |
| 14 | NF-39 | Kişiselleştirilebilir ana ekran | 6 | 5 | 4 | 5 | 7 | 6 | M |
| 15 | NF-42 | İnteraktif grafikler | 6 | 5 | 4 | 5 | 7 | 6 | M |
| 16 | NF-45 | Biyometrik doğrulama | 6 | 5 | 4 | 4 | 6 | 7 | S |
| 17 | NF-12 | Enerji tüketimi analizi | 5 | 5 | 4 | 4 | 6 | 6 | M |
| 18 | NF-13 | Şarj tamamlanma tahmini | 5 | 4 | 3 | 4 | 6 | 7 | S |
| 19 | NF-09 | Saat Smart Stack widget | 5 | 6 | 4 | 4 | 6 | 5 | M |
| 20 | NF-10 | Saat Action Button desteği | 5 | 6 | 4 | 4 | 6 | 5 | M |

## İlk geliştirilmesi önerilen 10 özellik

1. IMP-PRX-02 (XS, kullanıcı değeri 7)
2. IMP-PRX-01 (S, kullanıcı değeri 8)
3. FD-WCH-01 (S, kullanıcı değeri 7)
4. FD-DIAG-01 (S, kullanıcı değeri 6)
5. IMP-PRX-03 (S, kullanıcı değeri 6)
6. FD-SIRI-01 (S, kullanıcı değeri 5)
7. NF-11 (S, kullanıcı değeri 6)
8. NF-16 (S, kullanıcı değeri 6)
9. NF-28 (S, kullanıcı değeri 6)
10. NF-45 (S, kullanıcı değeri 6)

## Düşük eforlu, yüksek değerli özellikler

| ID | Özellik | Efor | Kullanıcı değeri |
|---|---|---|---:|
| IMP-PRX-02 | Geçersiz kalibrasyon gerekçesi görünür | XS | 7 |
| IMP-PRX-01 | Yakınlık döngüsü guard kalıcılığı | S | 8 |
| FD-WCH-01 | Saat kurulum durumu | S | 7 |
| FD-DIAG-01 | Cihaz içi tanı özeti | S | 6 |
| IMP-PRX-03 | ProximityCycleGuard kalıcılığı | S | 6 |
| FD-SIRI-01 | Son komut salt okunur intent | S | 5 |
| NF-11 | Şarj maliyeti hesaplama | S | 6 |
| NF-16 | Park süresi hatırlatıcısı | S | 6 |
| NF-28 | Şarj tamamlanma bildirimi | S | 6 |
| NF-45 | Biyometrik doğrulama | S | 6 |

## Yeni API gerektirmeyen özellikler

20 özellik (api-independent-features.md'de listelenen).

## Apple Watch'a özel yenilikçi özellikler

- Saat kurulum durumu (FD-WCH-01)
- Saat komut geçmişi (NF-07)
- Saat haptic feedback özelleştirme (NF-08)
- Saat Smart Stack widget (NF-09)
- Saat Action Button desteği (NF-10)
- Saat batarya trendi (NF-14)
- Saat şarj hedefi (NF-13)

## Yapay zekâ destekli özellikler

- Kullanım alışkanlıkları analizi (NF-33)
- Enerji tüketimi tahmini (NF-34)
- Anomali tespiti (NF-35)
- Akıllı hatırlatıcılar (NF-36)
- Doğal dil bilgi sorgulama (NF-37)
- Araç kullanım özeti (NF-38)

## PoC gerektiren özellikler

- Live Activity (FD-LA-01)
- Sürüş odağında yakınlığı duraklatma (FD-FOCUS-01)
- StandBy widget
- Control Center Controls
- Spotilight entegrasyonu

## Teknik olarak engellenmiş özellikler

- Arka planda kapı komutu (REJ-BG-01)
- Android ProximityService taşıma (REJ-FGS-01)
- Komut kuyruğu ve retry (REJ-QUEUE-01)
- LLM ile komut (REJ-LLM-01)
- Widget/complication komutu (REJ-WIDGET-01)
- CarPlay (REJ-CAR-01)
- Çevrimdışı komut kuyruğu (REJ-OFFLINE-01)