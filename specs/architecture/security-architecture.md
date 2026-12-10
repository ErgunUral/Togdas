# Security architecture

**Tarih:** 25.11.2026

## Güvenlik guard'ları

| Guard | Katman | Açıklama |
|---|---|---|
| Komut kapısı | Core | READY + taze telemetri (15 sn) |
| Onay kapısı | App | Kullanıcı onayı |
| ACK ≠ sonuç | Core | "Hazır" yalnız powerState == 4 |
| Yakınlık guard | Core | Tek bilet, uzaklaşma teyidi |
| Arka plan | App | Komut gönderilmez |
| Widget/Siri | Widget/App Intents | Salt okunur |

## Güvenlik sınırları

```
UI → ViewModel → Service → Core → BLE/Network → Araç
```

Her katman kendi güvenlik kontrolünü yapar.

## PII koruması

- VIN loglanmaz.
- Token Keychain'de.
- Complication VIN'siz.
- Tanı olaylarında PII filtrelenir.

## OWASP MASVS

Güncel ve doğrulanmış OWASP MASVS gereksinimleri referans alınır.

## Threat modeling

STRIDE yaklaşımıyla threat modeling gerçekleştirilir.

Her güvenlik riski için Threat ID, Description, Asset, Attack Surface, Security Boundary, Impact, Likelihood, Risk Level, Existing Control, Proposed Control, Residual Risk, Verification Method bilgileri oluşturulur.