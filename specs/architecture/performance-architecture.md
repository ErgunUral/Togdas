# Performans mimarisi

**Tarih:** 25.11.2026

## Performans hedefleri

| Metrik | Hedef | Ölçüm |
|---|---|---|
| Launch time | < 2 sn | Instruments Time Profiler |
| Screen render | < 16 ms (60fps) | Core Animation |
| Memory usage | < 100 MB | Allocations |
| Network request | < 3 sn | Network instrument |
| Battery | < %5/saat | Energy Log |

## Performans mimari kuralları

1. Main thread blocking yok.
2. Gereksiz re-render engelle.
3. Ağ isteği dedupe.
4. Cache kullan.
5. Lazy loading.
6. Polling optimize et.
7. Battery-efficient background task.

## Toqdas performans yapısı

- `WatchSnapshotThrottle`: snapshot gönderim darboğazı.
- `BleReconnectPolicy`: backoff ile yeniden bağlanma.
- `WidgetRefreshPolicy`: widget yenileme aralığı.
- `ProximityLatencyMeter`: yakınlık gecikmesi ölçümü.
- `NoticeThrottle`: bildirim susturma.
- `ChargingTargetPolicy`: şarj hedefi.

## Ölçüm yapmadan kesin değer belirtme

Ölçüm yapılmadan kesin performans kazanımı veya iyileştirme yüzdesi belirtme.

Ölçülemeyen bulguları `[MEASUREMENT-REQUIRED]` olarak işaretle.