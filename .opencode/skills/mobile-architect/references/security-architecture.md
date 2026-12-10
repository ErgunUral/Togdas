# Security architecture

## OWASP MASVS referansı

Güncel ve doğrulanmış OWASP MASVS gereksinimlerini referans al.

## Güvenlik alanları

- **Authentication:** Togg ID OAuth 2.0 PKCE.
- **Authorization:** Araç erişim kontrolü.
- **Session Management:** Token Keychain'de.
- **Secure Token Storage:** `SessionStore` (Keychain).
- **Keychain:** `PhoneKeyStore`, `CertificateCache`.
- **Secure Communication:** HTTPS, TLS.
- **Transport Security:** ATS (App Transport Security).
- **Sensitive Data Protection:** PII filtreleme, VIN loglamaz.
- **Input Validation:** Sanitizasyon, format kontrolü.
- **Replay Attack Protection:** Nonce, timestamp.
- **Command Authorization:** Komut kapısı (READY + taze telemetri).
- **Permission Management:** Bluetooth, Location, Microphone.
- **Privacy:** Veri minimizasyonu.
- **Data Minimization:** Yalnız gerekli veri.
- **Secure Logging:** PII redakte.
- **Secure Configuration:** Environment variable.
- **Dependency Security:** SPM, framework güncellemesi.
- **Threat Modeling:** STRIDE.
- **Security Boundary:** UI → ViewModel → Service → Core.
- **Least Privilege:** Minimum izin.
- **Fail-Safe Defaults:** Bilinmeyen durumda engelle.

## Güvenlik guard'ları

| Guard | Açıklama | Katman |
|---|---|---|
| Komut kapısı | READY + taze telemetri (15 sn) | Core (`BLECommandPolicy`) |
| Onay | Kullanıcı onayı olmadan komut yok | App (`CommandView`) |
| ACK ≠ sonuç | "Hazır" yalnız `powerState == 4` | Core (`LockAckNarration`) |
| Yakınlık guard | Tek bilet, uzaklaşma teyidi | Core (`ProximityCycleGuard`) |
| Arka plan | Komut gönderilmez | App (`ProximityDetectionMonitor`) |
| Widget/Siri | Salt okunur, güvenlik atlama yok | Widget/App Intents |
| Yetkisiz kontrol | Engelle | Core (`BLECommandPolicy`) |

## Güvenlik sınırları

```
UI → ViewModel → Service → Core → BLE/Network
```

Her katman kendi güvenlik kontrolünü yapar. UI seviyesindeki kontrol yeterli değildir.

## Threat modeling (STRIDE)

| Threat | Örnek | Kontrol |
|---|---|---|
| Spoofing | Sahte araç kimliği | Sertifika doğrulama |
| Tampering | Veri manipülasyonu | İmza doğrulama |
| Repudiation | Komut reddi | Command history, receipt |
| Information Disclosure | PII sızıntısı | Log filtreleme, VIN koruması |
| Denial of Service | Flood attack | Rate limiting, timeout |
| Elevation of Privilege | Yetkisiz komut | Komut kapısı, onay |

## Güvenlik risk değerlendirmesi

Her güvenlik riski için:

- Threat ID
- Threat Description
- Asset
- Attack Surface
- Security Boundary
- Impact
- Likelihood
- Risk Level
- Existing Control
- Proposed Control
- Residual Risk
- Verification Method

## Toqdas güvenlik invariantları

- UI ve yanıtlar Türkçe.
- Eksik veri `—` / "bilgi yok", asla 0.
- Widget'a VIN/token/komut yazılmaz.
- Konum/adres yalnızca sunucudan.
- Komutlar onay kapısından geçer.
- "2 sn güçlü sinyal alternatif açma yolu" bilinçli taşınmadı.
- Ses: kapalı komut seti; LLM komut yürütmez.
- iOS 16 uyumluluk korunur.
- Watch complication VIN'siz yazılır.
- Arka planda araç komutu gönderilmez.
- Android ön plan servisi iOS'a taşınmaz.