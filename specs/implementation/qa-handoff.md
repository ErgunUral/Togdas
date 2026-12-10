# QA Handoff

**Tarih:** 25.11.2026

## Geliştirilen özellikler

| Feature ID | Ad | Durum | QA Notları |
|---|---|---|---|
| IMP-PRX-02 | Geçersiz kalibrasyon gerekçesi görünür | READY_FOR_QA | Anahtar kapalıysa turuncu uyarı görünür |
| IMP-PRX-01 | Yakınlık döngüsü guard kalıcılığı | READY_FOR_QA | Oturum yenilenince guard korunur |
| IMP-PRX-03 | ProximityCycleGuard kalıcılığı | READY_FOR_QA | UserDefaults'a yazılır/okunur |
| FD-WCH-01 | Saat kurulum durumu | READY_FOR_QA | Account tab'da kart görünür |
| FD-DIAG-01 | Cihaz içi tanı özeti | READY_FOR_QA | Account tab'da son 5 olay görünür |
| FD-SIRI-01 | Son komut salt okunur intent | READY_FOR_QA | Siri'den "son komut" sorgulanabilir |

## Test gereksinimleri

- IMP-PRX-03: Birim test (4 test, geçti)
- IMP-PRX-02: UI test (manuel)
- IMP-PRX-01: Birim test (mevcut ProximityCycleGuard tests)
- FD-WCH-01: UI test (manuel)
- FD-DIAG-01: UI test (manuel)
- FD-SIRI-01: Birim test (manuel)

## Pozitif senaryolar

- Geçersiz kalibrasyon → anahtar kapalı, turuncu uyarı görünür
- Geçerli kalibrasyon → anahtar açılabilir
- Guard save/load round-trip → guard korunur
- Saat sync kaydı var → kart gösterilir
- Tanı olayları var → son 5 olay gösterilir
- Siri "son komut" → komut durumu döndürülür

## Negatif senaryolar

- Kalibrasyon geçersiz → anahtar kilitli kalır
- Guard kaydı yok → nil döner
- Saat sync kaydı yok → "bilinmiyor" gösterilir
- Tanı olayı yok → "kayıt yok" mesajı
- Son komut 24 saat eski → "bulunamadı" mesajı

## Edge case senaryoları

- Guard holdUntil süresi geçmiş → temizlenir
- Saat sync outcome "error" → turuncu uyarı
- Tanı olayı PII içeriyorsa → filtrelenmeli

## Güvenlik test gereksinimleri

- FD-DIAG-01: PII/VIN filtreleme doğrulanmalı
- FD-SIRI-01: Salt okunur, komut göndermez

## Erişilebilirlik test gereksinimleri

- Tüm kartlar VoiceOver ile okunabilir
- Dynamic Type uyumlu

## Bilinen sorunlar

- Saat uygulaması cihazda kurulu değil (watch build başarılı, install gerekli)
- Watch build'de ProximityCycleGuardStore target membership kontrol edilmeli