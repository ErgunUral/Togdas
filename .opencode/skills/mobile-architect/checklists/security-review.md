# Security Review Checklist

## Authentication

- [ ] OAuth 2.0 PKCE flow kullanılıyor
- [ ] Token Keychain'de saklanıyor
- [ ] Token refresh mekanizması var
- [ ] 401 durumunda yeniden giriş

## Authorization

- [ ] Komut kapısı mevcut (READY + taze telemetri)
- [ ] Onay kapısı mevcut
- [ ] Yetkisiz komut engelleniyor
- [ ] Yetki kontrolü servis katmanında

## Data protection

- [ ] PII loglanmıyor
- [ ] VIN loglanmıyor
- [ ] Token Keychain'de
- [ ] Sertifika Keychain'de
- [ ] Anahtar Keychain'de

## Input validation

- [ ] VIN sanitizasyonu
- [ ] RSSI aralık kontrolü
- [ ] Batarya aralık kontrolü
- [ ] Kullanıcı girdisi doğrulama

## Network security

- [ ] HTTPS kullanılıyor
- [ ] ATS aktif
- [ ] Certificate pinning (opsiyonel)
- [ ] PII log filtreleme

## WatchConnectivity security

- [ ] Complication VIN'siz
- [ ] Watch app komut göndermez
- [ ] WCSession verisi PII içermez
- [ ] Watch snapshot güvenli

## Physical device safety

- [ ] Arka planda komut gönderilmez
- [ ] Bilinmeyen durumda fail-closed
- [ ] Yetkisiz komut engellenir
- [ ] Android FGS iOS'a taşınmaz