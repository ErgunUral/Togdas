# Swift architecture

## View responsibility

View yalnızca görünüm. İş mantığı ViewModel'de.

```swift
struct DashboardView: View {
    @StateObject var vm: DashboardViewModel
    
    var body: some View {
        VStack {
            Text(vm.title)
            Button("Refresh") { vm.refresh() }
        }
    }
}
```

## ViewModel responsibility

ViewModel state yönetir, iş mantığını çalıştırır, View'a veri sağlar.

```swift
@MainActor
final class DashboardViewModel: ObservableObject {
    @Published var title = ""
    @Published var isLoading = false
    
    func refresh() async {
        isLoading = true
        defer { isLoading = false }
        title = await fetchTitle()
    }
}
```

## State ownership

| Kapsam | Araç |
|---|---|
| Tek view içi | `@State` |
| View hiyerarşisi | `@Binding`, `@StateObject` |
| Uygulama geneli | `@EnvironmentObject`, `@Observable` (iOS 17+) |
| Paylaşılan servis | `actor` + `@Observable` veya Combine |
| Karmaşık state | TCA Store |

## Observation

- `@Observable` (iOS 17+): otomatik change tracking, `@Published` gerekmez.
- `ObservableObject` + `@Published`: iOS 16+ uyumlu.
- `@StateObject`: View sahipliğinde.
- `@ObservedObject`: parent sahipliğinde.

## Dependency injection

### Protocol tabanlı

```swift
protocol UserRepository {
    func fetch(id: String) async throws -> User
}

struct UserService: UserRepository { ... }
```

### Environment key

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

### Test için mock

```swift
struct MockUserRepository: UserRepository {
    func fetch(id: String) async throws -> User { User(id: id, name: "Test") }
}
```

## MainActor

- UI güncellemeleri `@MainActor` ile izole edilmeli.
- `@Published` property'ler MainActor'da güncellenmeli.
- `Task { @MainActor in ... }` ile MainActor'a geç.

## Swift Concurrency

- Structured concurrency: `async let`, `TaskGroup`.
- Unstructured task: `Task { }`.
- Actor isolation: `actor` + `nonisolated`.
- Sendable: value types otomatik, class'lar `final` + `Sendable`.
- Task cancellation: `Task.checkCancellation()`.

## Deployment target uyumluluğu

- iOS 16+: `NavigationStack`, `PhotosPicker`, `@StateObject`.
- iOS 17+: `@Observable`, `#Preview`, `NavigationStack` improvements.
- watchOS 9+: `TimelineView`, `WidgetKit`.
- Mevcut hedefi gerekçesiz değiştirme.

## Modül sınırları

- Feature modülleri Core'a bağımlı, birbirine bağımlı değil.
- DesignSystem, Core'a bağımlı.
- App target tüm modülleri birleştirir.
- Circular dependency yasak.

## Kod kalitesi

- Force unwrap yasak: `guard let`, `if let`, nil coalescing.
- `DispatchQueue.main.async` yerine `@MainActor`.
- Singleton abuse: DI kullan.
- God View: alt view'lere böl.
- View içinde iş mantığı: ViewModel'e taşı.