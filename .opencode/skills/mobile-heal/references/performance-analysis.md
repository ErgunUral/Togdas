# Performans analizi

## Ölçüm araçları

### Instruments
- **Time Profiler:** CPU overuse, hot path.
- **Allocations:** Memory leak, excessive allocation.
- **Network:** Duplicate requests, timeout, bandwidth.
- **Energy Log:** Battery consumption.
- **Core Animation:** Rendering performance, frame drops.
- **Leaks:** Memory leak tespiti.

### Xcode
- **Main Thread Checker:** UI on background thread.
- **Address Sanitizer:** Memory corruption.
- **Thread Sanitizer:** Data race.
- **Memory Graph Debugger:** Retain cycle.

### SwiftLint / SwiftFormat
- Kod kalitesi ve stil.
- Performans anti-pattern tespiti.

## Performans hedefleri

| Metrik | Hedef | Ölçüm |
|---|---|---|
| Launch time | < 2 sn | Instruments Time Profiler |
| Screen render | < 16 ms (60fps) | Core Animation |
| Memory usage | < 100 MB | Allocations |
| Network request | < 3 sn | Network instrument |
| Battery | < %5/saat | Energy Log |

## Yaygın performans sorunları

### Memory
- Retain cycle: `[weak self]` kullan.
- Büyük veri: pagination, lazy loading.
- Image cache: NSCache kullan.
- Closure capture: weak reference.

### CPU
- Main thread blocking: async kullan.
- Gereksiz hesaplama: cache, memoize.
- Büyük JSON: streaming parse.
- Regex: precompile.

### Network
- Duplicate request: dedupe.
- Polling: aralık optimize et.
- Cache: HTTP cache, local cache.
- Timeout: uygun değer.

### Battery
- Background task: minimum.
- Location: significant change, not continuous.
- BLE: RSSI polling optimize.
- Push notification: APNs, local poll yok.

## Profiling komutları

```bash
# Time Profiler
xctrace record --template "Time Profiler" --launch -- <app>

# Allocations
xctrace record --template "Allocations" --launch -- <app>

# Network
xctrace record --template "Network" --launch -- <app>

# Energy
xctrace record --template "Energy" --launch -- <app>
```

## Performans optimizasyonu

### SwiftUI
- `@StateObject` yerine `@ObservedObject` (parent owns).
- `@State` küçük state için.
- `Equatable` conformance ile gereksiz re-render engelle.
- `id` ile view identity.
- `LazyVStack` / `LazyHStack` ile lazy loading.

### Combine
- `throttle` / `debounce` ile event sıklığını azalt.
- `removeDuplicates` ile tekrar engelle.
- `store(in: &cancellables)` ile iptal.

### Core Data / SwiftData
- Fetch batch size.
- Predicate ile filtrele.
- Background context.

### Image
- Downscale: `UIGraphicsImageRenderer`.
- JPEG compression: quality 0.8.
- Cache: `NSCache`.
- Async loading: `AsyncImage`.

## Performans raporu

Her performans analizi sonunda:

- Hot path listesi
- Memory leak listesi
- CPU overuse listesi
- Network duplicate listesi
- Battery consumption listesi
- Önerilen optimizasyonlar
- Tahmini etki (önce/sonra)