# Dependency injection

## Protocol tabanlı

```swift
protocol UserRepository {
    func fetch(id: String) async throws -> User
}

struct UserService: UserRepository { ... }

// View'da:
@Environment(\.userRepository) var repo
```

## Environment key

```swift
private struct UserRepositoryKey: EnvironmentKey {
    static let defaultValue: UserRepository = UserService()
}

extension EnvironmentValues {
    var userRepository: UserRepository {
        get { self[UserRepositoryKey.self] }
        set { self[UserRepositoryKey.self] = newValue }
    }
}
```

## Test için mock

```swift
struct MockUserRepository: UserRepository {
    func fetch(id: String) async throws -> User { User(id: id, name: "Test") }
}
// Preview/test'te: .environment(\.userRepository, MockUserRepository())
```

## Toqdas DI yapısı

- `App/DIContainer.swift`: composition root.
- `ToggAPIClient` protocol: API soyutlaması.
- `BLEService` protocol: BLE soyutlaması.
- `SessionStoring` protocol: Session soyutlaması.
- `NotificationPosting` protocol: Bildirim soyutlaması.

## DI kuralları

1. Bağımlılıklar protocol ile enjekte edilir.
2. Concrete type'lar composition root'ta oluşturulur.
3. Test için mock/stub/fake kullanılır.
4. Singleton abuse yasak: `shared` yerine DI.
5. Environment key ile view'a enjekte et.

## DI anti-pattern'ler

- **Singleton abuse:** `shared` instance'lar test edilemez.
- **Hardcoded dependency:** `let service = UserService()` → DI kullan.
- **Service locator:** Global registry → constructor injection.
- **Over-injection:** Çok fazla bağımlılık → UseCase ile grupla.

## DI ve test edilebilirlik

- Protocol tabanlı bağımlılıklar mock'lanabilir.
- Environment key ile test ortamı kurulabilir.
- Preview için mock data provider.

## DI ve SwiftUI

```swift
// View'da:
@Environment(\.userRepository) var repo

// Preview'da:
#Preview {
    MyView()
        .environment(\.userRepository, MockUserRepository())
}
```

## DI ve watchOS

- WatchLink: tek instance, `@StateObject`.
- WatchConnectivity: `WCSession.default`.
- Complication: `WatchComplicationStore` (app group).