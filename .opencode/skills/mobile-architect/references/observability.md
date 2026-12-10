# Observability

## Gözlemlenebilirlik alanları

- **Structured Logging:** OSLog, Logger.
- **Logger categories:** BLE, Network, Proximity, Watch, Widget.
- **Correlation ID:** İstek zinciri.
- **Request ID:** Her istek için unique ID.
- **Command ID:** Komut kimliği.
- **Error tracking:** Hata kaydı.
- **Crash reporting:** Crash log.
- **Performance monitoring:** Launch, render, memory.
- **Network metrics:** Latency, error rate.
- **State transitions:** Durum geçişleri.
- **Synchronization events:** Watch/iPhone sync.
- **Diagnostic events:** BLE, proximity, connection.
- **Privacy-safe telemetry:** PII filtreli.

## OSLog

```swift
import os
let logger = Logger(subsystem: "com.toqdas.ios", category: "BLE")
logger.debug("BLE state: \(state)")
logger.error("Command failed: \(error)")
```

## Toqdas diagnostic yapıları

- `BLEDiagnosticReport`: BLE tanı raporu.
- `BLEDiagnosticEvent`: tanı olayı.
- `BLEDiagnosticLogExporter`: tanı dışa aktarma.
- `WatchDiagnostics`: saat olay günlüğü.
- `BlePhaseLog`: BLE faz günlüğü.
- `BlePhase`: BLE faz durumu.

## Gizlilik

- Hassas kullanıcı bilgilerini loglama.
- Token değerlerini loglama.
- API key bilgilerini loglama.
- Kimlik doğrulama verilerini loglama.
- VIN loglama (PII).
- Complication verisi VIN'siz.

## Observability kuralları

1. Tüm önemli olayları logla.
2. PII filtrele.
3. Correlation ID kullan.
4. Crash log topla.
5. Performance metriklerini kaydet.
6. State geçişlerini logla.
7. Network metriklerini kaydet.

## Crash reporting

- Crash log: `~/Library/Logs/DiagnosticReports/`
- Stack trace analizi.
- Thread bilgisi.
- Memory address.
- Reproduce ve fix.

## Performance monitoring

- Launch time.
- Screen render time.
- Memory usage.
- CPU usage.
- Battery consumption.
- Network latency.