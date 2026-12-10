# Tehdit modelleme

## STRIDE yaklaşımı

Her tehdit için:

| Alan | Açıklama |
|---|---|
| Threat ID | TM-NNNN |
| Threat Description | Tehdit tanımı |
| Asset | Hedef varlık |
| Attack Surface | Saldırı yüzeyi |
| Security Boundary | Güvenlik sınırı |
| Impact | Etki (Low/Medium/High/Critical) |
| Likelihood | Olasılık (Low/Medium/High) |
| Risk Level | Risk seviyesi |
| Existing Control | Mevcut kontrol |
| Proposed Control | Önerilen kontrol |
| Residual Risk | Kalan risk |
| Verification Method | Doğrulama yöntemi |

## Toqdas tehdit modeli

### Araç kontrol komutları

| Threat | Asset | Attack Surface | Impact | Likelihood | Risk | Control |
|---|---|---|---|---|---|---|
| Yetkisiz kilit açma | Araç | BLE/Network | Critical | Low | Medium | Komut kapısı + onay |
| Komut replay | Araç | Network | High | Low | Medium | Nonce + timestamp |
| Komut interception | Araç | BLE | High | Low | Low | Sertifika tabanlı auth |
| Yetkisiz erişim | Araç | App | Critical | Low | Low | Togg ID + sertifika |

### Veri güvenliği

| Threat | Asset | Attack Surface | Impact | Likelihood | Risk | Control |
|---|---|---|---|---|---|---|
| PII sızıntısı | Kullanıcı verisi | Log | Medium | Medium | Medium | Log filtreleme |
| Token çalınması | Auth token | Storage | Critical | Low | Low | Keychain |
| VIN sızıntısı | Araç kimliği | Log/Widget | Medium | Medium | Medium | VIN filtreleme |
| Sertifika çalınması | Dijital anahtar | Storage | Critical | Low | Low | Keychain |

### Yakınlık

| Threat | Asset | Attack Surface | Impact | Likelihood | Risk | Control |
|---|---|---|---|---|---|---|
| Spoofing (sahte RSSI) | Araç | BLE | High | Low | Low | Kalibrasyon + guard |
| Replay (tekrar komut) | Araç | BLE | High | Low | Low | Tek bilet |
| Relay attack | Araç | BLE | High | Low | Low | Sertifika + distance |

### WatchConnectivity

| Threat | Asset | Attack Surface | Impact | Likelihood | Risk | Control |
|---|---|---|---|---|---|---|
| Mesaj manipülasyonu | Araç durumu | WCSession | Medium | Low | Low | İmzalı veri |
| Stale data | Araç durumu | Watch | Medium | Medium | Medium | Tazelik kontrolü |
| Yetkisiz komut | Araç | Watch | Critical | Low | Low | Guard kuralları |

## Threat modeling süreci

1. **Asset belirle:** Hangi varlık korunacak?
2. **Attack surface belirle:** Nereden saldırı gelebilir?
3. **Security boundary belirle:** Hangi sınır koruyor?
4. **Impact analizi:** Etki ne?
5. **Likelihood analizi:** Olasılık ne?
6. **Risk seviyesi:** Impact × Likelihood.
7. **Kontrol:** Mevcut ve önerilen kontroller.
8. **Doğrulama:** Nasıl doğrulanır?