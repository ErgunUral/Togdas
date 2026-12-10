# watchOS architecture

## Watch app yapısı

```
Watch/
├── ToqdasWatchApp.swift    # App entry, WatchGarageView
└── Widget/
    └── ToqdasWatchWidget.swift  # Complication
```

## Watch app kuralları

- Watch araca BLE açmaz.
- Komutlar iPhone üzerinden WCSession ile iletilir.
- Snapshot iPhone'dan application context ile gelir.
- Watch yalnız gösterim ve komut isteği yapar.
- Complication salt okunur, komut göndermez.

## watchOS lifecycle

- `scenePhase == .active`: uygulama ön planda.
- `scenePhase == .inactive`: geçiş durumu.
- `scenePhase == .background`: arka plan.
- `onAppear`: uygulama açıldığında.
- `onChange(of: scenePhase)`: durum değişikliğinde.

## Watch UI

- `TimelineView`: periyodik güncelleme.
- `ScrollView`: kaydırılabilir içerik.
- `VStack` / `HStack`: layout.
- `Button`: komut isteği.
- `Label`: metrik gösterimi.

## Complication

- `TimelineProvider`: veri sağlar.
- 4 aile: rectangular, circular, inline, corner.
- VIN'siz kopya: `complicationCopy`.
- App group: `group.com.toqdas.ios`.
- Salt okunur, komut göndermez.

## Widget (iOS)

- `TimelineProvider`: veri sağlar.
- `StaticConfiguration`: statik widget.
- Salt okunur, komut göndermez.
- App group ile veri paylaşımı.

## watchOS performans

- Battery: gereksiz ağ isteği yapma.
- Memory: watchOS'ta sınırlı bellek.
- TimelineView: periyodik güncelleme için.
- Complication: timeline provider ile veri sağla.

## watchOS erişilebilirlik

- VoiceOver: etiketler.
- Dynamic Type: metin boyutu.
- Reduce Motion: animasyon azaltma.

## watchOS test

- Simulator: `generic/platform=watchOS Simulator`.
- Cihaz: `id=<WATCH_UDID>`.
- WCSession test: fiziksel cihaz gerekir.
- Complication test: kadran düzenleme.