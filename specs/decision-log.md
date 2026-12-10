# Karar günlüğü

**Tarih:** 25.11.2026

## Açık kararlar

| ID | Karar | Durum | Seçenekler | Öneri |
|---|---|---|---|---|
| KARAR-AÇIK-DIS-01 | Live Activity hangi senaryoda kullanılacak? | Açık | Şarj hedefi / Kilit doğrulama | Şarj hedefi (POC) |
| KARAR-AÇIK-DIS-02 | Cihaz içi tanı özeti nerede gösterilecek? | Açık | Ayarlar / CommandView | CommandView |
| KARAR-AÇIK-DIS-03 | Guard kalıcılığı için hangi depolama? | Açık | UserDefaults / dosya | UserDefaults (mevcut pattern) |
| KARAR-AÇIK-WUI-01 | Araç fotoğrafı watch'a aktarılacak mı? | Açık | Evet / Hayır (yer tutucu) | Hayır (yer tutucu) |
| KARAR-AÇIK-WUI-02 | Watch metinleri Localizable'a taşınacak mı? | Açık | Evet / Hayır | Hayır (mevcut TR string) |
| KARAR-AÇIK-WUI-03 | Watch UI snapshot/XCUITest hedefi eklenecek mi? | Açık | Evet / Hayır | Hayır (manuel kontrol) |

## Varsayımlar

| ID | Varsayım | Kaynak |
|---|---|---|
| [VARSAYIM-01] | iPhone uygulaması arka plana geçince BLE bağlantısı korunur. | UIBackgroundModes bluetooth-central |
| [VARSAYIM-02] | Saat uygulaması kurulu değilse WCSession hata verir. | WatchLink.noteSync |
| [VARSAYIM-03] | Guard kalıcılığı UserDefaults ile sağlanabilir. | ProximitySettings pattern |

## POC gerekli

| ID | Konu | Neden |
|---|---|---|
| [POC-GEREKLİ-01] | Live Activity entitlement | ActivityKit yetkisi doğrulanmalı |
| [POC-GEREKLİ-02] | Focus Filter Intent | Apple dokümantasyonu incelemeli |
| [POC-GEREKLİ-03] | StandBy widget | iOS 17+ özgü |

## Bağımlılıklar

| ID | Bağımlılık | Etki |
|---|---|---|
| [BAĞIMLILIK-01] | ActivityKit entitlement | Live Activity |
| [BAĞIMLILIK-02] | FocusFilterIntent | Sürüş odağı |
| [BAĞIMLILIK-03] | Araç BLE sinyali | Yakınlık otomasyonu |
| [BAĞIMLILIK-04] | iOS platform kısıtları | Arka plan komutu |

## Bilinçli retler

| ID | Ret | Neden |
|---|---|---|
| REJ-BG-01 | Arka planda kapı komutu | iOS uyanma garantisi yok. |
| REJ-FGS-01 | Android ProximityService taşıma | Platform desteklemez. |
| REJ-QUEUE-01 | Komut kuyruğu ve retry | İnvariant. |
| REJ-LLM-01 | LLM ile komut | Ses kümesi kapalı. |
| REJ-WIDGET-01 | Widget/complication komutu | Salt okunur invariant. |
| REJ-CAR-01 | CarPlay | Entitlement ve araç protokolü yok. |
| REJ-OFFLINE-01 | Çevrimdışı komut kuyruğu | İnvariant. |
