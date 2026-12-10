# Güvenlik kuralları

## PII ve gizli bilgi

- VIN, token, sertifika, özel anahtar loglanmaz.
- Test fixture'larında gerçek kullanıcı verisi kullanılmaz.
- Raporlarda PII redakte edilir.
- UserDefaults'a hassas veri yazılmaz (Keychain kullan).
- Complication ve Widget'a VIN yazılmaz.

## Credential yönetimi

- Keychain: `PhoneKeyStore`, `SessionStore`.
- Token: `SessionStore` (UserDefaults değil).
- API key: environment variable veya config, hardcoded değil.
- OAuth: PKCE flow, client secret yok.

## Güvenlik guard'ları

- Komut kapısı: READY + taze imzalı telemetri (15 sn).
- Onay: Kullanıcı onayı olmadan komut gönderilmez.
- ACK ≠ fiziksel sonuç. "Hazır" yalnız `powerState == 4`.
- Yakınlık: `ProximityCycleGuard` ile tek bilet.
- Arka plan: komut gönderilmez.
- Widget/Siri/Shortcuts: güvenlik mekanizmalarını atlama.
- Yetkisiz araç kontrolü: engelle.

## Güvenlik açığı tespiti

- Hardcoded credentials: `grep -rn "password\|secret\|token\|apiKey" --include='*.swift'`
- Exposed API keys: config dosyalarında.
- Insecure token storage: UserDefaults'da token.
- Sensitive data logging: `print` ile PII.
- Authentication bypass: guard'sız endpoint.
- Authorization bypass: yetki kontrolü eksik.
- Missing input validation: kullanıcı girdisi doğrulanmıyor.
- Insecure data persistence: şifrelenmemiş dosya.
- Unsafe command execution: shell injection.
- Missing security guard: komut kapısı bypass.

## Güvenlik onarımı

- Hardcoded secret → environment variable.
- UserDefaults token → Keychain.
- PII log → filtrele veya kaldır.
- Guard eksik → onay kapısı ekle.
- Input validation → sanitize et.
- Insecure persistence → şifrele.

## Güvenlik politikası değişikliği

Güvenlik politikasını değiştiren düzeltmeleri otomatik uygulama. Kullanıcı onayı gerektir.

- Authentication değişikliği → [APPROVAL-REQUIRED]
- Authorization değişikliği → [APPROVAL-REQUIRED]
- Security guard değişikliği → [APPROVAL-REQUIRED]
- Entitlement değişikliği → [APPROVAL-REQUIRED]

## Toqdas güvenlik invariantları

- UI ve yanıtlar Türkçe.
- Eksik veri `—` / "bilgi yok", asla 0.
- Widget'a VIN/token/komut yazılmaz.
- Konum/adres yalnızca sunucudan; istemci geocoding yok.
- Komutlar onay kapısından geçer.
- "2 sn güçlü sinyal alternatif açma yolu" bilinçli taşınmadı.
- Ses: kapalı komut seti; LLM komut yürütmez.
- iOS 16 uyumluluk korunur.
- Watch complication VIN'siz yazılır.
- Arka planda araç komutu gönderilmez.
- Android ön plan servisi iOS'a taşınmaz.