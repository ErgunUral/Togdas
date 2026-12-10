# State management

## Durum sahipliği

| Kapsam | Araç | Açıklama |
|---|---|---|
| Tek view içi | `@State` | View'a ait geçici state |
| View hiyerarşisi | `@Binding` | Parent'tan child'a |
| View sahipliğinde | `@StateObject` | View owns the object |
| Parent sahipliğinde | `@ObservedObject` | Parent owns, child observes |
| Uygulama geneli | `@EnvironmentObject` | App-level shared state |
| iOS 17+ | `@Observable` | Otomatik change tracking |
| Paylaşılan servis | `actor` + `@Observable` | Thread-safe |

## Durum geçişleri

Her state için:

- **Entry Condition:** State'e geçiş koşulu.
- **Exit Condition:** State'ten çıkış koşulu.
- **Allowed Transition:** İzin verilen geçişler.
- **Forbidden Transition:** Yasak geçişler.
- **Trigger:** Geçişi tetikleyen olay.
- **Guard:** Geçiş öncesi kontrol.
- **Side Effect:** Geçiş sırasında yapılan işlem.
- **UI Representation:** UI'da nasıl gösterilir.
- **Error Recovery:** Hata durumunda toparlanma.
- **Test Condition:** Test koşulu.

## State modelleri

### Proximity state

- `unknown` → `near` → `far` → `near` (döngü)
- `near` → `far` (uzaklaşma, 4 ardışık örnek)
- Guard: yeni uzak-geri yaklaşma kanıtı gerekli

### BLE state

- `idle` → `connecting` → `authenticating` → `ready` → `idle`
- `ready` → `disconnected` → `connecting` (reconnect)
- Guard: READY + taze telemetri

### Command state

- `idle` → `queued` → `sent` → `acknowledged` → `verified` / `failed`
- `failed` → `idle` (retry yok)

### Watch state

- `waiting` → `connected` → `stale` → `connected`
- `connected` → `disconnected` → `waiting`

## State machine yaklaşımı

Karmaşık iş akışları için State Machine kullan:

```swift
enum ProximityState: Equatable {
    case unknown
    case near
    case far
    case approaching
    case departing
}
```

State geçişleri guard ile kontrol edilir.

## Toqdas state yönetimi

- `DashboardViewModel`: tab, telemetry, error state.
- `ProximityViewModel`: enabled, profile, calibration, guard.
- `ClimateViewModel`: climateOn, temperature, known.
- `BleConnection`: state, telemetry, rssi.
- `WatchLink`: snapshot, reachable, installed.

## State sahipliği kuralları

1. State tek bir owner'da olmalı.
2. Paylaşılan state `@Observable` veya `@EnvironmentObject` ile.
3. View'a ait state `@State` ile.
4. ViewModel state `@Published` ile.
5. Actor izolasyonu ile thread-safe state.

## State ve concurrency

- `@MainActor` ile UI state izolasyonu.
- `actor` ile paylaşılan state izolasyonu.
- `Sendable` ile state transferi.
- `Task` ile async state güncellemesi.

## State ve test edilebilirlik

- State geçişleri birim test edilebilir.
- Guard'lar saf fonksiyon.
- Deterministik test için clock injection.