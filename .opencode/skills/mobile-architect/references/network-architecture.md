# Network architecture

## API client

- `ToggAPIClient` protocol: soyutlama.
- `ToggAPI` concrete implementation.
- `URLSession` + async/await.
- Request builder, response decoder.

## Network katmanı

```
App → ToggAPIClient (protocol) → ToggAPI (concrete) → URLSession → Server
```

## Authentication

- OAuth 2.0 PKCE flow.
- Token: `SessionStore` (Keychain).
- Token refresh: otomatik.
- 401 → yeniden giriş.

## Error handling

- `AppError`: kullanıcıya yönelik hata.
- `HTTPError`: HTTP status code.
- Error mapping: server error → AppError.
- Retry policy: exponential backoff.
- Timeout: 30 sn (ayarlanabilir).

## Retry policy

- Network error: 3 retry, exponential backoff.
- 5xx: 2 retry.
- 4xx: retry yok.
- Timeout: 1 retry.
- Idempotency: veri değiştiren komutlar için.

## Cache yönetimi

- `CloudSnapshotStore`: bulut verisi cache.
- `VehicleStateSnapshotStore`: son BLE telemetri.
- `ChargingSessionStore`: şarj oturumu.
- Cache invalidation: TTL, manual refresh.

## Network reachability

- `NWPathMonitor` ile bağlantı durumu.
- Offline handling: cache'den göster.
- Reconnect: otomatik.

## API sözleşmesi

- Endpoint: `ToggAPI` metodları.
- Request: DTO (Codable).
- Response: DTO (Codable).
- Error: `AppError`.

## API versioning

- Endpoint'te version: `/api/v1/`, `/api/v2/`.
- Breaking change: yeni version.
- Backward compatibility: eski version desteklenir.

## Observability

- Request ID: her istek için unique ID.
- Correlation ID: istek zinciri.
- Logging: request/response (PII filtreli).
- Metrics: latency, error rate.

## Toqdas network katmanı

- `ToggAPI`: concrete client.
- `ToggAPIClient`: protocol.
- `SessionStore`: token yönetimi.
- `NetworkRetryPolicy`: retry kuralları.
- `BleTimeoutPolicy`: BLE timeout.

## Güvenlik

- HTTPS: tüm istekler.
- Certificate pinning: opsiyonel.
- Token: Keychain'de saklanır.
- PII: loglarda filtrelenir.