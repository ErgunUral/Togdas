# Özellik boşluk analizi

**Tarih:** 25.11.2026

## Mevcut Toqdas vs rakip karşılaştırma

İnternet erişimi bulunmadığından doğrulanmış rakip karşılaştırma yapılamamıştır. Aşağıdaki boşluklar mevcut kod tabanı ve iş kuralları analizinden çıkarılmıştır.

## Tespit edilen boşluklar

| ID | Boşluk | Kategori | Mevcut durum | Öneri |
|---|---|---|---|---|
| GAP-01 | Saat kurulum durumu görünmüyor | UX | `toqdas.watch.sync.v1` sessizce kaydediliyor | UI'da göster |
| GAP-02 | Guard kalıcılığı yok | Mimari | `farSeenInCycle` bellekte, oturum yenilenince sıfırlanıyor | UserDefaults'a yaz |
| GAP-03 | Geçersiz kalibrasyon gerekçesi sürekli görünmüyor | UX | Anahtar kapalıysa sadece tooltip | Sürekli göster |
| GAP-04 | Live Activity yok | Platform | ActivityKit kullanılmıyor | POC |
| GAP-05 | Son komut salt okunur intent yok | Siri | `ShortcutAction` yalnız kilit/bagaj | Intent ekle |
| GAP-06 | Cihaz içi tanı özeti yok | Tanı | Plist çekme gerekli | Düz metin özet |
| GAP-07 | Yakınlık açma guard'ı çok katı | UX | Yeni uzak-geri yaklaşma kanıtı gerekli | Kullanıcıya açıkla |
| GAP-08 | Arka planda komut yok | Platform | `ProximityDetectionMonitor` komut göndermez | Desteklenmez (invariant) |
| GAP-09 | Android FGS taşınamaz | Platform | Platform kısıtı | Desteklenmez |
| GAP-10 | Watch app kurulumu sessiz | UX | `isWatchAppInstalled` kontrolü var ama UI'da yok | Göster |

## Boşluk kategorileri

| Kategori | Sayı | Öncelik |
|---|---:|---|
| UX iyileştirme | 4 | P1 |
| Mimari iyileştirme | 1 | P1 |
| Platform özelliği | 2 | P2 |
| Yeni özellik | 3 | P2 |

## Doğrulanmış rakip boşlukları

İnternet erişimi bulunmadığından doğrulanmış rakip boşluğu bulunmamaktadır. Tüm rakip boşlukları [RESEARCH-REQUIRED] olarak işaretlenmiştir.