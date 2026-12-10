# Swift Concurrency

## Actor isolation

### MainActor

```swift
@MainActor
final class MyViewModel: ObservableObject {
    @Published var state = "idle"
    
    func update() {
        state = "updated" // Main thread'de
    }
}
```

- UI güncellemeleri `@MainActor` ile izole edilmeli.
- `@Published` property'ler MainActor'da güncellenmeli.
- `Task { @MainActor in ... }` ile MainActor'a geç.

### Actor

```swift
actor DataStore {
    private var cache: [String: Data] = [:]
    
    func get(key: String) -> Data? { cache[key] }
    func set(key: String, value: Data) { cache[key] = value }
}
```

- Actor izolasyonu veri yarışını engeller.
- `nonisolated` ile actor dışı erişim.
- `@unchecked Sendable` geçici çözüm, borç.

## Sendable

### Uyumlu tipler

- Value types (struct, enum) otomatik Sendable.
- Class'lar `final` + `Sendable` protocol.
- `@unchecked Sendable` geçici, tam izolasyon borcu.

### Yaygın hatalar

| Hata | Neden | Çözüm |
|---|---|---|
| "Type does not conform to Sendable" | Class Sendable değil | `final` + `Sendable` veya `@unchecked` |
| "Mutation of captured var" | Closure'da mutasyon | Actor veya lock kullan |
| "Data race" | Paylaşılan mutable state | Actor izolasyonu |

## Task yönetimi

### Structured concurrency

```swift
func fetch() async {
    async let a = fetchA()
    async let b = fetchB()
    let (resultA, resultB) = await (a, b)
}
```

### Unstructured task

```swift
Task { @MainActor in
    await viewModel.load()
}
```

- `Task` iptal edilebilir.
- `Task.detached` izole context.
- `Task.checkCancellation()` ile iptal kontrolü.

### Task cancellation

```swift
func longOperation() async throws {
    for item in items {
        try Task.checkCancellation()
        await process(item)
    }
}
```

- `Task.isCancelled` ile kontrol.
- `try Task.checkCancellation()` ile iptal fırlat.
- İptal edilen task'ı temizle.

## Continuation

```swift
func fetchValue() async -> Int {
    await withCheckedContinuation { continuation in
        someCallback { result in
            continuation.resume(returning: result)
        }
    }
}
```

- `withCheckedContinuation`: debug modunda kontrol.
- `withUnsafeContinuation`: performans, kontrol yok.
- `resume` yalnız bir kez çağrılmalı.
- İptal: `withTaskCancellationHandler`.

## Yaygın concurrency hataları

| Hata | Neden | Çözüm |
|---|---|---|
| "Actor-isolated property" | MainActor dışında erişim | `@MainActor` veya `Task { @MainActor in }` |
| "Sendable" uyumsuzluğu | Paylaşılan mutable state | Actor veya value type |
| "Deadlock" | Actor reentrancy | Reentrancy kontrol et |
| "Task leak" | İptal edilmeyen task | `store(in: &cancellables)` |
| "Data race" | Eşzamanlı erişim | Actor izolasyonu |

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