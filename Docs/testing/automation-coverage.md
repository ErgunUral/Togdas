# Toqdas iOS — Automation Coverage

**Tarih:** 23.11.2026

## Özet Metrikler

| Metrik | Değer | Not |
|---|---:|---|
| SPM test dosyası | 84 | `Tests/*.swift` |
| SPM otomatik test | 660 | `swift test --no-parallel`, 0 fail |
| UI test dosyası | 12 | `UITests/*.swift` |
| UI test çalıştırma (bu tur) | 0 | Not Run |
| F-VEH-05 store senaryosu | 6/6 | Automated |
| F-VEH-05 UI picker akışı | 0 | Manuel/Not Run |

## Dağılım (yaklaşık, dosya bazlı)

| Seviye | Otomatik | Not Run |
|---|---:|---:|
| Unit (SPM) | 660 | 0 |
| Integration mock | Kısmi (SPM içinde) | Ayrı suite raporu yok |
| UI (XCUITest) | Mevcut (12 dosya) | Bu tur çalıştırılmadı |

## Boşluklar

- PhotosPicker/UI sistem etkileşimleri için stabil XCUITest tasarımı gerekli.
- Gerçek cihaz BLE/proximity saha senaryoları otomasyona kapalı (manuel).
- ToggAPI URLProtocol integration testleri genişletilmeli.
