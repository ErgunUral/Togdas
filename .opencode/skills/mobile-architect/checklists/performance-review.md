# Performance Review Checklist

## Launch

- [ ] Launch time < 2 sn
- [ ] Cold start optimize edildi
- [ ] Warm start optimize edildi

## Rendering

- [ ] Screen render < 16 ms (60fps)
- [ ] Gereksiz re-render yok
- [ ] Lazy loading kullanılıyor
- [ ] Image downscale yapılıyor

## Memory

- [ ] Memory usage < 100 MB
- [ ] Memory leak yok
- [ ] Retain cycle yok
- [ ] Image cache kullanılıyor

## Network

- [ ] Network request < 3 sn
- [ ] Duplicate request yok
- [ ] Cache kullanılıyor
- [ ] Timeout uygun

## Battery

- [ ] Battery consumption < %5/saat
- [ ] Background task minimize
- [ ] BLE polling optimize
- [ ] Push notification kullanılıyor

## Instruments

- [ ] Time Profiler çalıştırıldı
- [ ] Allocations çalıştırıldı
- [ ] Network çalıştırıldı
- [ ] Energy Log çalıştırıldı
- [ ] Leaks çalıştırıldı