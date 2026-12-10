# watchOS örnek

## WatchLink mimarisi

- `WatchLink`: tek instance, `@StateObject` / `@ObservedObject`.
- `publish(snapshot:)`: iPhone'dan snapshot yayınlar.
- `publish(names:)`: araç adları yayınlar.
- `request(_:)`: saatte komut isteği.
- `requestRefresh()`: saatte veri yenileme isteği.
- `accept(_:)`: saatte context kabul.
- `cache(_:)`: saatte cache.
- `flush()`: iPhone'da context gönder.

## WatchGarageView

- Hero durum kartı.
- Durum bandı (Araç verisi / iPhone).
- Metrik grid (2 sütun).
- Komut düğmeleri (Kilitle/Aç/Bagaj).
- Yakınlık otomasyonu bölümü.
- Ses/bildirim ayarları.

## Complication

- 4 aile: rectangular, circular, inline, corner.
- VIN'siz kopya: `complicationCopy`.
- App group: `group.com.toqdas.ios`.
- Salt okunur, komut göndermez.

## WatchConnectivity kuralları

1. iPhone snapshot yayınlar, saat kabul eder.
2. Saat snapshot'ı cache'ler.
3. Saat komut isteği gönderir, iPhone işler.
4. iPhone sonucu kuyruklanmış kanaldan döner.
5. Complication VIN'siz kopya alır.