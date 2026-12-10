# Kullanıcı geri bildirim analizi

**Tarih:** 25.11.2026  
**Durum:** [RESEARCH-REQUIRED] — internet erişimi bulunmadığından kullanıcı yorumları ve topluluk geri bildirimleri araştırılamamıştır.

## Analiz çerçevesi

- App Store yorumları
- Kullanıcı toplulukları (forumlar, Reddit)
- GitHub projeleri
- Güncel teknoloji kaynakları

## Mevcut uygulama güçlü yönleri (kod tabanından)

- BLE dijital anahtar ile araç kontrolü
- Yakınlık otomasyonu (açma/kilitleme)
- Geofence tabanlı otomasyon
- Klima kontrolü
- Şarj yönetimi ve EPDK istasyonları
- Apple Watch desteği (snapshot, komut isteği, complication)
- Widget (salt okunur)
- Sesli komut (cihaz içi tanıma)
- Shortcuts entegrasyonu
- Araç fotoğrafı (yerel)
- Senaryo rehberi
- Tanı raporu ve dışa aktarma

## Mevcut uygulama zayıf yönleri (kod tabanından)

- Arka planda araç komutu gönderilemiyor (platform kısıtı)
- Saat kurulum durumu UI'da görünmüyor
- Yakınlık guard'ı oturum yenilenince sıfırlanıyor
- Geçersiz kalibrasyon gerekçesi sürekli görünmüyor
- Live Activity yok
- Son komut salt okunur intent yok
- Cihaz içi tanı özeti yok
- Watch app kurulum durumu sessizce kaydediliyor

## Olası kullanıcı şikayetleri (tahmin, [RESEARCH-REQUIRED])

- "Yakınlaşınca açmıyor" → guard mekanizması, geçersiz kalibrasyon
- "Uzaklaşınca kilitlemiyor" → otomasyon kapalı, sinyal zayıf
- "Saat bağlanmıyor" → WCSession reachability, saat uygulaması kurulu değil
- "Kilit verisi eski" → telemetri tazeliği, snapshot güncel değil

## Doğrulanmış geri bildirim

İnternet erişimi bulunmadığından doğrulanmış kullanıcı geri bildirimi bulunmamaktadır. Tüm kullanıcı geri bildirimleri [RESEARCH-REQUIRED] olarak işaretlenmiştir.