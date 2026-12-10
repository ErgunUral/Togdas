# Risk analizi

**Tarih:** 25.11.2026

## Risk matrisi

| Risk ID | Risk | Etki | Olasılık | Azaltım |
|---|---|---|---|---|
| R-DIS-01 | Live Activity entitlement yok | Orta | Yüksek | [POC-GEREKLİ] yetki kontrolü |
| R-DIS-02 | Focus Filter API karmaşık | Orta | Orta | Apple dokümantasyonu incele |
| R-DIS-03 | Guard kalıcılığı yanlış kanıt | Orta | Düşük | Birim test ile doğrula |
| R-DIS-04 | Saat kurulum durumu stale | Düşük | Orta | Son outcome zamanı göster |
| R-DIS-05 | Tanı özeti PII sızıntısı | Yüksek | Düşük | VIN/token filtrele |
| R-PRX-01 | Kalibrasyon geçersiz kalır | Orta | Orta | Gerekçe sürekli göster |
| R-PRX-02 | Guard sıfırlanma hatası | Orta | Düşük | Fresh cycle logu ekle |
| R-SIG-01 | Zayıf sinyalde komut kopması | Yüksek | Yüksek | Zayıf sinyal backoff, kullanıcı bilgilendirme |
| R-BLE-01 | Araç oturumu kapanması | Yüksek | Yüksek | Reconnect budget, onarım kilidi |
| R-WATCH-01 | WCSession reachable dalgalanması | Düşük | Yüksek | Reachable'ı kopma sayma |
| R-UI-01 | Sheet modifier kaybı | Orta | Düşük | Build + UI smoke |

## Bağımlılık riskleri

| Bağımlılık | Risk | Azaltım |
|---|---|---|
| ActivityKit entitlement | [BAĞIMLILIK] | POC ile doğrula |
| FocusFilterIntent | [BAĞIMLILIK] | Apple dokümantasyonu |
| Araç BLE sinyali | [BAĞIMLILIK] | Kullanıcı konumlandırma, kalibrasyon |
| iOS platform kısıtları | [BAĞIMLILIK] | Arka plan komutu önerme |

## Güvenlik riskleri

| Risk | Azaltım |
|---|---|
| PII/VIN loglama | Loglarda VIN yazılmaz. Tanı özetinde filtre. |
| Anahtar sızıntısı | Keychain, sertifika yenileme. |
| Komut yetkisiz gönderimi | Onay kapısı, READY + taze telemetri. |

## Performans riskleri

| Risk | Azaltım |
|---|---|
| Snapshot throttle | Önemli alanlar anında geçer. |
| Zayıf sinyal backoff | Deep weak cooldown. |
| Widget yenileme | 60 sn taban. |
| Saat snapshot boyutu | Throttle + önemli alan bypass. |
