# Reliability architecture

## Hata yönetimi stratejisi

Her hata durumunda:

1. **Detect:** Hatayı tespit et.
2. **Classify:** Hata kategorisini belirle.
3. **Propagate:** Hatayı uygun katmana ilet.
4. **Handle:** Kullanıcıya göster veya sessizce toparla.
5. **Recover:** Toparlanma stratejisi uygula.
6. **Report:** Hatayı logla.

## Hata senaryoları

| Senaryo | Kullanıcı davranışı | Sistem toparlanması |
|---|---|---|
| Network failure | "Bağlantı yok" mesajı | Cache'den göster, retry |
| Connection loss | "Bağlantı kesildi" | Reconnect, state reconcile |
| API timeout | "Zaman aşımı" | Retry, exponential backoff |
| Authentication failure | "Yeniden giriş" | Token refresh, login ekranı |
| Invalid response | "Veri okunamadı" | Error state, retry |
| Partial failure | Kısmi veri göster | Retry eksik veri |
| Duplicate response | Tekrar işleme | Idempotency |
| Out-of-order response | En yeni veriyi kullan | Timestamp kontrolü |
| Stale response | Eski veri gösterme | Freshness kontrolü |
| Concurrent requests | Dedupe | Request deduplication |
| Task cancellation | Sessiz iptal | Cleanup |
| App termination | State kaydet | State restoration |
| App restart | State yükle | State restoration |
| Background transition | Durum koru | State preservation |
| Watch disconnect | "iPhone arka planda" | Cache göster |
| Bluetooth disconnect | "Bağlantı kesildi" | Reconnect |
| Permission revoked | İzin iste | Permission flow |
| Storage failure | "Veri okunamadı" | Fallback |

## Toparlanma stratejileri

- **Graceful degradation:** Kısmi işlevsellik.
- **Error propagation:** Hatayı üst katmana ilet.
- **Error mapping:** Server error → AppError.
- **Exponential backoff:** Retry aralığı artır.
- **Circuit breaker:** Aşırı hata durumunda durdur.
- **Request deduplication:** Aynı isteği tekrar gönderme.
- **State reconciliation:** State'i yeniden senkronize et.
- **Timeout management:** Uygun timeout.
- **Recovery strategy:** Toparlanma planı.
- **Idempotency:** Aynı komutu tekrar gönderme.

## Fail-safe defaults

Güvenliği etkileyen işlemlerde başarısızlık durumunda güvenli varsayılan davranışı koru:

- Komut gönderilemiyorsa gönderme.
- Araç durumu bilinmiyorsa "bilinmiyor" göster.
- Yetki yoksa engelle.
- Bağlantı yoksa cache göster.

## Toqdas reliability yapısı

- `BleReconnectPolicy`: backoff + reconnect.
- `ProximityCycleGuard`: ambiguity protection.
- `AutoUnlockReverifyPolicy`: tek doğrulama denemesi.
- `LockVerificationPolicy`: 90 sn doğrulama penceresi.
- `VehicleCommandStatusStore`: bildirim dedupe.
- `NoticeThrottle`: bildirim susturma.
- `WatchSnapshotThrottle`: snapshot darboğazı.
- `WidgetRefreshPolicy`: widget yenileme aralığı.