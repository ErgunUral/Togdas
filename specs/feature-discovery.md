# Özellik keşfi

**Tarih:** 25.11.2026  
**Kural:** Mevcut özellik yeni özellik diye yazılmaz. Doğrulanamayan yetenek uydurulmaz.

## Alan bazlı sonuç

| Alan | Sonuç |
|---|---|
| Araç kontrolü | Kilit, aç, bagaj, cam, klima, hızlı çalıştır var. Yeni komut türü yok. |
| Yakınlık | Var. Boşluk: guard kalıcılığı ve kalibrasyon mesajı. Arka plan komutu desteklenmez. |
| Bildirim | Var: 12 V, lastik, bakım, şarj hedefi, yakınlık. Yeni kanal uydurulmaz. |
| Batarya / şarj | Canlı kart, geçmiş, hedef, bütçe, EPDK var. Live Activity yok. |
| Konum | Geofence ve EPDK sıralama var. Yeni konum servisi yok. |
| Siri / Shortcuts | Kilit, aç, bagaj var. Durum ve harcama salt okunur intent var. Son komut intent'i yok. |
| Widget | Salt okunur var. Widget'tan komut desteklenmez. |
| Live Activities | Kod ve entitlement kanıtı yok. [POC-GEREKLİ] |
| Complication | Dört aile var. Yeni aile önerilmez. |
| Kişiselleştirme | Tema, yoğunluk, öncelik motoru var. |
| Kimlik | Togg ID, sertifika, anahtar paylaşımı var. |
| Çevrimdışı | Son bilinen durum var. Çevrimdışı komut kuyruğu desteklenmez. |
| Hata kurtarma | Onarım kilidi, eşleşme kurtarma, tanı dışa aktarma var. |
| Enerji | Throttle, zayıf sinyal beklemesi, saat snapshot aralığı var. |
| Yapay zekâ | Kapalı ses kümesi var. LLM komut yürütmesi desteklenmez. |
| CarPlay | Entitlement ve protokol kanıtı yok. [BAĞIMLILIK] Desteklenmez. |
| Android FGS taşıma | Desteklenmez. |

## Keşfedilen yeni işler

Yalnız kodda karşılığı olmayan ve mevcut veriyle kurulabilecek işler:

1. **FD-WCH-01** iPhone'da saat kurulum ve eşitleme durumu.
2. **FD-SIRI-01** Son komut sonucu için salt okunur App Intent.
3. **FD-LA-01** Şarj veya kilit doğrulama Live Activity. [POC-GEREKLİ]
4. **FD-FOCUS-01** Sürüş odağında yakınlığı duraklatma. [POC-GEREKLİ]
5. **FD-DIAG-01** Mevcut tanı olaylarından cihaz içi düz metin özet. Komut yürütmez.

## İyileştirme, yeni özellik değil

1. **IMP-PRX-01** `ProximityCycleGuard` uzaklaşma kanıtını oturum yenilenmesinde kaybetmesin.
2. **IMP-PRX-02** Geçersiz kalibrasyonda anahtarın neden kilitli olduğu sürekli yazılsın.

## Bilinçli ret

| ID | Ret | Neden |
|---|---|---|
| REJ-BG-01 | Arka planda kapı komutu | iOS uyanma garantisi yok. Mevcut monitör komut göndermez. |
| REJ-FGS-01 | Android ProximityService taşıma | Platform desteklemez. |
| REJ-QUEUE-01 | Komut kuyruğu ve retry | İnvariant. |
| REJ-LLM-01 | LLM ile komut | Ses kümesi kapalı. |
| REJ-WIDGET-01 | Widget veya complication komutu | Salt okunur invariant. |
| REJ-CAR-01 | CarPlay | [BAĞIMLILIK] Entitlement ve araç protokolü yok. |
