# Mimari ilkeler

**Tarih:** 25.11.2026

## İlkeler

1. **Modülerlik:** Her modül tek sorumluluk.
2. **Test edilebilirlik:** Protocol tabanlı, mock/stub desteği.
3. **Güvenlik:** Guard mekanizmaları, fail-closed.
4. **Performans:** Main thread blocking yok, cache kullan.
5. **Güvenilirlik:** Error handling, retry, recovery.
6. **Gözlemlenebilirlik:** Logging, diagnostics, crash reporting.
7. **Sürdürülebilirlik:** Dokümantasyon, ADR.
8. **Platform uyumluluğu:** iOS 16+, Swift 6.

## Bağımlılık kuralları

- App → Core: izin verilen.
- Watch → Core, Shared: izin verilen.
- Widget → Core: izin verilen.
- Shared → Core: izin verilen.
- Core → Foundation: izin verilen.
- Circular dependency: yasak.

## Güvenlik ilkeleri

- Güvenlik kontrolleri yalnızca UI seviyesinde değil.
- Kritik komutlar servis ve domain katmanında doğrulanır.
- Arka planda araç kontrol komutu gönderilmez.
- Bilinmeyen durumda fail-closed.