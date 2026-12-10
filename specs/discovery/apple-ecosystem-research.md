# Apple ekosistem araştırması

**Tarih:** 25.11.2026

## Mevcut Apple ekosistem yetenekleri

| Yetenek | Durum | Not |
|---|---|---|
| Siri Shortcuts | Mevcut | `CarShortcuts.swift`, `ShortcutLink.swift` — kilit, aç, bagaj, sürüş |
| Salt okunur Siri Intent | Mevcut | `ReadOnlyIntents.swift` — araç durumu, harcama |
| WidgetKit | Mevcut | `ToqdasWidget.swift` — salt okunur snapshot |
| Watch Complication | Mevcut | 4 aile (rectangular, circular, inline, corner) |
| App Groups | Mevcut | `group.com.toqdas.ios` |
| Deep Links | Mevcut | `toqdas://`, `superapp://` |
| App Intents | Mevcut | `LockCarIntent`, `UnlockCarIntent`, `TrunkOpenIntent`, `TrunkCloseIntent` |
| Voice Recognition | Mevcut | Cihaz içi tanıma, kapalı komut kümesi |
| Dynamic Island | [RESEARCH-REQUIRED] | iOS 16.1+ ActivityKit |
| Live Activities | [RESEARCH-REQUIRED] | ActivityKit, entitlement gerekli |
| StandBy | [RESEARCH-REQUIRED] | iOS 17+ |
| Control Center Controls | [RESEARCH-REQUIRED] | iOS 18+ |
| Action Button | [RESEARCH-REQUIRED] | iPhone 15 Pro+ |
| Spotlight | [RESEARCH-REQUIRED] | Core Spotlight |
| iCloud | [RESEARCH-REQUIRED] | CloudKit |
| Universal Links | [RESEARCH-REQUIRED] | Associated domains |
| Smart Stack | [RESEARCH-REQUIRED] | WidgetKit Smart Stack |

## Araştırma kaynakları

- Apple Developer Documentation (resmi)
- WWDC 2024/2025 oturumları
- Apple Human Interface Guidelines

## Doğrulanmış yetenekler

Mevcut kod tabanından doğrulanmış:
- `App/CarShortcuts.swift` — 4 App Intent (kilit, aç, bagaj aç, bagaj kapat)
- `App/ReadOnlyIntents.swift` — 2 salt okunur intent (araç durumu, harcama)
- `App/ShortcutLink.swift` — URL → action dönüşümü
- `Widget/ToqdasWidget.swift` — salt okunur widget
- `Watch/Widget/ToqdasWatchWidget.swift` — 4 complication ailesi
- `App/VoiceAssistant.swift` — cihaz içi tanıma, kapalı komut kümesi

## [RESEARCH-REQUIRED] yetenekler

İnternet erişimi bulunmadığından resmi Apple dokümantasyonu doğrulanamamıştır. ActivityKit, FocusFilterIntent, Control Center Controls, StandBy, Spotlight, iCloud ve Universal Links yetenekleri [RESEARCH-REQUIRED] olarak işaretlenmiştir.