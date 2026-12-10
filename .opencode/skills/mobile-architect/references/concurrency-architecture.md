# Concurrency architecture

## Swift Concurrency stratejisi

- `async` / `await` ile asenkron işlemler.
- `Task` ile unstructured concurrency.
- `async let` / `TaskGroup` ile structured concurrency.
- `actor` ile paylaşılan state izolasyonu.
- `@MainActor` ile UI state izolasyonu.
- `Sendable` ile thread-safe transfer.

## Actor izolasyonu

```swift
actor DataStore {
    private var cache: [String: Data] = [:]
    func get(key: String) -> Data? { cache[key] }
    func set(key: String, value: Data) { cache[key] = value }
}
```

- Actor izolasyonu veri yarışını engeller.
- `nonisolated` ile actor dışı erişim.
- `@unchecked Sendable` geçici, tam izolasyon borcu.

## Task yönetimi

- `Task { @MainActor in ... }`: UI güncellemesi.
- `Task.detached`: izole context.
- `Task.checkCancellation()`: iptal kontrolü.
- `store(in: &cancellables)`: Combine iptal.

## Combine

- `@Published`: ObservableObject property.
- `sink`: Publisher'a abone ol.
- `throttle` / `debounce`: event sıklığını azalt.
- `removeDuplicates`: tekrar engelle.

## Concurrency kuralları

1. UI güncellemeleri `@MainActor` ile.
2. Paylaşılan mutable state `actor` ile.
3. Ağ isteği async/await ile.
4. BLE callback'leri MainActor'a geç.
5. Task iptal kontrolü yap.
6. `Sendable` uyumluluğunu doğrula.
7. Thread Sanitizer ile test et.

## Toqdas concurrency yapısı

- `BleConnection`: `@MainActor` izole.
- `DashboardViewModel`: `@MainActor` izole.
- `ProximityViewModel`: `@MainActor` izole.
- `WatchLink`: `@unchecked Sendable`, WCSession delegate.
- `ToggAPI`: async/await, actor-safe.
- `ProximityCycleGuard`: value type, Sendable.

## Yaygın concurrency hataları

| Hata | Neden | Çözüm |
|---|---|---|
| Actor-isolated property | MainActor dışında erişim | `@MainActor` veya `Task { @MainActor in }` |
| Sendable uyumsuzluğu | Paylaşılan mutable state | Actor veya value type |
| Deadlock | Actor reentrancy | Reentrancy kontrol et |
| Task leak | İptal edilmeyen task | `store(in: &cancellables)` |
| Data race | Eşzamanlı erişim | Actor izolasyonu |

## Main thread blocking

- Ağ isteği main thread'de yapma.
- `Task { await fetch() }` kullan.
- `DispatchQueue.main.async` yerine `@MainActor`.
- Instruments ile main thread blocking kontrol et.

## Concurrency test

- Thread Sanitizer: data race tespiti.
- `-sanitize=thread` build flag.
- Main Thread Checker: UI on background thread.
- `@MainActor` test: `@MainActor func testX()`.

## Swift 6 migrasyonu

- `swift-tools-version: 6.0`
- `SWIFT_VERSION=6.0`
- `@unchecked Sendable` geçici, tam actor izolasyonu Faz 6 borcu.
- Strict concurrency checking: `SWIFT_STRICT_CONCURRENCY = complete`
- Aşamalı: önce warning, sonra error.