# Yeni özellik keşfi

**Tarih:** 25.11.2026

## Keşif yöntemi

Mevcut kod tabanı, mevcut özellikler, Apple platform yetenekleri ve iş kuralları analiz edilerek yeni özellikler keşfedildi. Mevcut özellikler tekrar önerilmedi. Teknik olarak anlamsız özellikler üretilmedi.

## Keşfedilen özellikler (40+)

### Araç Yönetimi

| ID | Özellik | Açıklama | Değer |
|---|---|---|---|
| NF-01 | Araç kullanım geçmişi | Günlük/haftalık/aylık sürüş ve kilit geçmişi | Yüksek |
| NF-02 | Araç sağlık özeti | Batarya, lastik, bakım durumunu tek ekranda göster | Orta |
| NF-03 | Araç ayarları senkronizasyonu | Klima hedefi, proximity profili cihazlar arası sync | Orta |
| NF-04 | Araç profil kartı | Araç fotoğrafı, model, plaka, erişim seviyesi tek kart | Düşük |
| NF-05 | Çoklu araç karşılaştırması | İki aracı yan yana batarya/menzil karşılaştır | Düşük |

### Apple Watch

| ID | Özellik | Açıklama | Değer |
|---|---|---|---|
| NF-06 | Saat kurulum durumu | iPhone'da saat kurulum/eşitleme durumu göster | Orta |
| NF-07 | Saat komut geçmişi | Son komutlar saatte gösterilsin | Düşük |
| NF-08 | Saat haptic feedback özelleştirme | Kilit/aç için farklı haptic desenleri | Düşük |
| NF-09 | Saat Smart Stack widget | Smart Stack'a Toqdas widget ekle | Orta |
| NF-10 | Saat Action Button desteği | iPhone 15 Pro+ Action Button ile kilitle/aç | Orta |

### Batarya ve Şarj

| ID | Özellik | Açıklama | Değer |
|---|---|---|---|
| NF-11 | Şarj maliyeti hesaplama | kWh × birim fiyat ile tahmini maliyet | Orta |
| NF-12 | Enerji tüketimi analizi | Sürüş başına kWh/100km trendi | Orta |
| NF-13 | Şarj tamamlanma tahmini | Mevcut hız ile tahmini bitiş | Orta |
| NF-14 | Batarya sağlığı analizi | 12V trendinden batarya sağlığı çıkarımı | Düşük |
| NF-15 | Şarj alışkanlıkları | Haftalık şarj zamanı dağılımı | Düşük |

### Konum ve Seyahat

| ID | Özellik | Açıklama | Değer |
|---|---|---|---|
| NF-16 | Park süresi hatırlatıcısı | Park süresi X saati aştığında bildirim | Orta |
| NF-17 | Konum tabanlı hatırlatıcılar | "Araca yaklaştığında bagajı kontrol et" | Düşük |
| NF-18 | Geofence tabanlı bilgilendirme | Bölgeye girince/çıkınca bildirim | Düşük |
| NF-19 | Park konumu paylaşımı | Park konumunu mesaj/mail ile paylaş | Düşük |
| NF-20 | Seyahat maliyeti | Sürüş başına tahmini maliyet | Düşük |

### Apple Ekosistemi

| ID | Özellik | Açıklama | Değer |
|---|---|---|---|
| NF-21 | Live Activity (şarj) | Şarj hedefi Live Activity ile göster | Orta |
| NF-22 | Live Activity (kilit doğrulama) | Kilit doğrulama durumu Live Activity | Düşük |
| NF-23 | Son komut salt okunur intent | Siri'den son komut sonucunu sorgula | Düşük |
| NF-24 | StandBy widget | iOS 17+ StandBy modunda widget | Düşük |
| NF-25 | Spotlight entegrasyonu | Araç durumunu Spotlight'ta ara | Düşük |
| NF-26 | Control Center Controls | iOS 18+ Control Center'da kilitle/aç | Orta |
| NF-27 | Universal Links | Deep link ile araç kontrolü | Düşük |

### Akıllı Bildirimler

| ID | Özellik | Açıklama | Değer |
|---|---|---|---|
| NF-28 | Şarj tamamlanma bildirimi | Hedefe ulaşıldığında bildirim | Orta |
| NF-29 | Güvenlik olay bildirimi | Kilit açma/kapama bildirimi | Düşük |
| NF-30 | Bağlantı bildirimi | BLE bağlantı kaybı bildirimi | Düşük |
| NF-31 | Kişiselleştirilebilir bildirimler | Bildirim türlerini aç/kapat | Düşük |
| NF-32 | Akıllı bildirim filtreleme | Gece sessiz mod, önemli bildirimler | Düşük |

### Yapay Zekâ

| ID | Özellik | Açıklama | Değer |
|---|---|---|---|
| NF-33 | Kullanım alışkanlıkları analizi | Sürüş/şarj alışkanlıkları raporu | Orta |
| NF-34 | Enerji tüketimi tahmini | Gelecek sürüş için tahmini tüketim | Düşük |
| NF-35 | Anomali tespiti | Normal dışı enerji tüketimi uyarı | Düşük |
| NF-36 | Akıllı hatırlatıcılar | Kullanım alışkanlıklarına dayalı hatırlatıcı | Düşük |
| NF-37 | Doğal dil bilgi sorgulama | "Aracım ne zaman şarj edildi?" | Düşük |
| NF-38 | Araç kullanım özeti | Haftalık/aylık özet raporu | Düşük |

### Kullanıcı Deneyimi

| ID | Özellik | Açıklama | Değer |
|---|---|---|---|
| NF-39 | Kişiselleştirilebilir ana ekran | Kart sıralama ve gizleme | Orta |
| NF-40 | Favori işlemler | Sık kullanılan komutları favorile | Düşük |
| NF-41 | Hızlı erişim menüsü | Long press ile hızlı komut | Düşük |
| NF-42 | İnteraktif grafikler | Şarj/batarya trend grafikleri | Orta |
| NF-43 | Gelişmiş onboarding | İlk kurulum rehberi | Düşük |
| NF-44 | Dark Mode iyileştirme | Sistem temasına uyum | Düşük |

### Güvenlik ve Gizlilik

| ID | Özellik | Açıklama | Değer |
|---|---|---|---|
| NF-45 | Biyometrik doğrulama | Face ID ile komut onayı | Orta |
| NF-46 | Güvenlik olay geçmişi | Kilit/aç/komut geçmişi | Düşük |
| NF-47 | Gizlilik kontrolleri | Veri paylaşımı ayarları | Düşük |
| NF-48 | Hassas veri koruma | Fotoğraf şifreleme | Düşük |

### Analitik ve Raporlama

| ID | Özellik | Açıklama | Değer |
|---|---|---|---|
| NF-49 | Günlük kullanım raporu | Günlük araç kullanım özeti | Düşük |
| NF-50 | Haftalık kullanım raporu | Haftalık özet | Düşük |
| NF-51 | Enerji tüketimi karşılaştırması | Hafta/hafta karşılaştırma | Düşük |
| NF-52 | Şarj maliyeti raporu | Aylık şarj maliyeti | Düşük |
| NF-53 | PDF/CSV rapor dışa aktarma | Raporları dışa aktar | Düşük |

### Cihaz içi Tanı

| ID | Özellik | Açıklama | Değer |
|---|---|---|---|
| NF-54 | Cihaz içi tanı özeti | BLE tanı olaylarını düz metin oku | Orta |
| NF-55 | Saat kurulum durumu | iPhone'da saat kurulum/eşitleme durumu | Orta |

### Yakınlık İyileştirme

| ID | Özellik | Açıklama | Değer |
|---|---|---|---|
| NF-56 | Yakınlık döngüsü guard kalıcılığı | Oturum yenilenmesinde guard koru | Orta |
| NF-57 | Geçersiz kalibrasyon gerekçesi görünür | Anahtar neden kilitli sürekli göster | Düşük |
| NF-58 | Saat kurulum durumu görünür | Saat kurulum hatası UI'da göster | Düşük |

## Toplam: 58 yeni özellik adayı

Mevcut 64 özellik ile birlikte toplam 122 özellik. Yeni özellikler mevcut özelliklerin tekrarı değildir. Teknik olarak anlamsız özellikler üretilmemiştir.