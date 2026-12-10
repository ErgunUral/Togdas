# Proje durumu

**Tarih:** 25.11.2026  
**Proje:** Toqdas  
**Platform:** iOS 16+, watchOS 9+, Swift 6  
**Branch:** main

## Mevcut durum

- **SPM testleri:** 664/0 (660 + 4 ProximityCycleGuardStoreTests)
- **Xcode ToqdasTests:** 16/16 (önceki tur)
- **Xcode ToqdasUITests:** bu turda koşulmadı
- **iOS build:** BUILD SUCCEEDED
- **watchOS build:** BUILD SUCCEEDED
- **Git:** clean (son commit bf8e817 F-VEH-05, + uncommitted değişiklikler)

## Tamamlanan özellikler

64 mevcut + 6 yeni = 70 özellik (IMP-PRX-02, IMP-PRX-01, IMP-PRX-03, FD-WCH-01, FD-DIAG-01, FD-SIRI-01)

## Açık kararlar

- KARAR-AÇIK-DIS-01: Live Activity hangi senaryoda?
- KARAR-AÇIK-DIS-02: Tanı özeti nerede gösterilecek?
- KARAR-AÇIK-DIS-03: Guard kalıcılığı için hangi depolama?
- KARAR-AÇIK-WUI-01: Araç fotoğrafı watch'a aktarılacak mı?
- KARAR-AÇIK-WUI-02: Watch metinleri Localizable'a taşınacak mı?
- KARAR-AÇIK-WUI-03: Watch UI snapshot/XCUITest hedefi eklenecek mi?

## Blocker'lar

- Live Activity entitlement (POC_REQUIRED)
- Focus Filter Intent (POC_REQUIRED)
- Saat uygulaması cihazda kurulu değil
- Android F0 saha doğrulaması (kullanıcı kararıyla hariç)
- iOS proximity saha doğrulaması (araç erişimi gerekli)

## Skill durumu

| Skill | Durum |
|---|---|
| mobile-planner | COMPLETED (discovery, planlama) |
| mobile-architect | COMPLETED (manual) |
| mobile-generator | COMPLETED (6 özellik geliştirildi) |
| mobile-test-generator | COMPLETED (test stratejisi, envanter) |
| mobile-reviewer | COMPLETED (manual) |
| mobile-heal | NOT_STARTED |
