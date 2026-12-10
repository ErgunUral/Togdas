# Toqdas iOS — Test Improvement Plan

**Tarih:** 23.11.2026

## P0 / P1

| Madde | Aksiyon | Beklenen Fayda |
|---|---|---|
| F-VEH-05 UI smoke | XCUITest’e PhotosPicker mock/launch-argument destekli senaryo ekle; en az placeholder→fotoğraf→kaldır akışı | UI regresyon yakalama |
| ToggAPI integration | URLProtocol stub ile `vehicles/details/climateStatus` başarı/hata/timeout testleri | Ağ katmanı güveni |
| ToqdasUITests koşumu | CI/simülatörde düzenli smoke koşusu, `.xcresult` arşivi | Otomatik geri bildirim |

## P2

| Madde | Aksiyon | Beklenen Fayda |
|---|---|---|
| ViewModel UI binding | DashboardViewModel/ClimateViewModel için snapshot/state testlerini genişlet | Davranış regresyonu azaltma |
| Accessibility audit | Kritik ekranlarda VoiceOver/Dynamic Type XCUITest denetimi | Erişilebilirlik güvencesi |
| Flaky izleme | XCUITest için tekrar koşu ve quarantine etiketi | Güvenilir CI |

## P3

| Madde | Aksiyon | Beklenen Fayda |
|---|---|---|
| Performans/baseline | Launch, scroll, fotoğraf yükleme basit ölçümleri | Regresyon görünürlüğü |
| Test data factory | Sentetik Vehicle/Telemetry/Photo fixture yardımcıları | Test okunabilirliği |
