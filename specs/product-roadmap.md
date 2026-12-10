# Ürün yol haritası

**Tarih:** 25.11.2026

## Quick Wins (1 sprint)

| ID | Ad | Efor | Not |
|---|---|---|---|
| IMP-PRX-02 | Geçersiz kalibrasyon gerekçesi görünür | XS | Anahtar neden kilitli sürekli yazılsın |
| IMP-PRX-01 | Yakınlık döngüsü guard kalıcılığı | S | Oturum yenilenmesinde farSeenInCycle korunsun |
| FD-WCH-01 | iPhone'da saat kurulum ve eşitleme durumu | S | `toqdas.watch.sync.v1` okuma |
| FD-DIAG-01 | Cihaz içi tanı özeti | S | BLEDiagnosticReport, WatchDiagnostics |
| IMP-PRX-03 | ProximityCycleGuard kalıcılığı | S | UserDefaults'a yaz |

## Short-Term (2-3 sprint)

| ID | Ad | Efor | Not |
|---|---|---|---|
| FD-SIRI-01 | Son komut sonucu salt okunur App Intent | S | VehicleCommandStatusStore okuma |
| EPIC-WUI-01 | Watch UI görsel yenileme | M | Hero durum, metrik grid, aksiyon alanı |
| F-VEH-05 | Araç fotoğrafı | M | VIN başına yerel fotoğraf |

## Mid-Term (3-6 sprint)

| ID | Ad | Efor | Not |
|---|---|---|---|
| FD-LA-01 | Live Activity POC | M | ActivityKit, entitlement gerekli |
| FD-FOCUS-01 | Sürüş odağında yakınlığı duraklatma | M | FocusFilterIntent araştırma |

## Long-Term / Experimental

| ID | Ad | Not |
|---|---|---|
| FD-LA-01 (tam) | Live Activity tam uygulama | POC başarılı olursa |
| StandBy widget | iOS 17+ StandBy widget | [POC-GEREKLİ] |

## Bilinçli olarak yapılmayacaklar

| ID | Ret | Neden |
|---|---|---|
| REJ-BG-01 | Arka planda kapı komutu | iOS uyanma garantisi yok |
| REJ-FGS-01 | Android ProximityService taşıma | Platform desteklemez |
| REJ-QUEUE-01 | Komut kuyruğu ve retry | İnvariant |
| REJ-LLM-01 | LLM ile komut | Ses kümesi kapalı |
| REJ-WIDGET-01 | Widget/complication komutu | Salt okunur invariant |
| REJ-CAR-01 | CarPlay | Entitlement ve araç protokolü yok |
| REJ-OFFLINE-01 | Çevrimdışı komut kuyruğu | İnvariant |
