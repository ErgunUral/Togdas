# Bilinen sorunlar

**Tarih:** 25.11.2026

## Açık sorunlar

| ID | Sorun | Etki | Durum |
|---|---|---|---|
| KI-01 | Saat uygulaması cihazda kurulu değil | Watch build başarılı, install gerekli | Açık |
| KI-02 | Watch build'de ProximityCycleGuardStore target membership kontrol edilmeli | Build başarılı, test gerekli | Açık |
| KI-03 | FD-DIAG-01 tanı olaylarında PII filtreleme | Kontrol edildi, test edilmedi | Açık |
| KI-04 | XCUITest kapsamı düşük | Test generator ile genişletilmeli | Açık |
| KI-05 | pbxproj duplicate build file uyarıları | Pre-existing, build engellemiyor | Açık |

## Çözülen sorunlar

| ID | Sorun | Çözüm |
|---|---|---|
| KI-06 | Sheet modifier kaybı (P3-04 refactor) | Tüm sheet'ler geri bağlandı |
| KI-07 | ProximityCycleGuardStore iOS target membership | pbxproj'da iOS sources phase'e eklendi |
| KI-08 | Watch sync status UI'da yok | watchSyncStatusCard eklendi |
| KI-09 | Cihaz içi tanı özeti yok | deviceDiagnosticsCard eklendi |
| KI-10 | Son komut salt okunur intent yok | LastCommandIntent eklendi |