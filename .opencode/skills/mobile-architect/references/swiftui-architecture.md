# SwiftUI architecture

## View responsibility

View yalnızca görünüm. İş mantığı ViewModel'de. View < 200 satır.

## ViewModel responsibility

ViewModel state yönetir, iş mantığını çalıştırır, View'a veri sağlar.

## State ownership

| Kapsam | Araç | Açıklama |
|---|---|---|
| Tek view içi | `@State` | View'a ait geçici state |
| View hiyerarşisi | `@Binding` | Parent'tan child'a |
| View sahipliğinde | `@StateObject` | View owns the object |
| Parent sahipliğinde | `@ObservedObject` | Parent owns, child observes |
| Uygulama geneli | `@EnvironmentObject` | App-level shared state |
| iOS 17+ | `@Observable` | Otomatik change tracking |
| Paylaşılan servis | `actor` + `@Observable` | Thread-safe |

## Navigation

### NavigationStack + değer tabanlı (iOS 16+)

```swift
enum Route: Hashable {
    case detail(Item)
    case settings
}

struct RootView: View {
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            HomeView()
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .detail(let item): DetailView(item: item)
                    case .settings: SettingsView()
                    }
                }
        }
    }
}
```

### Deep linking

```swift
.onOpenURL { url in
    if let route = Route(url: url) { path.append(route) }
}
```

## View lifecycle

- `onAppear`: View görünür olduğunda.
- `onDisappear`: View kaybolduğunda.
- `task`: Async iş başlatır, view kaybolunca iptal eder.
- `onChange(of:)`: Değer değiştiğinde.

## Scene lifecycle

- `scenePhase == .active`: Ön planda.
- `scenePhase == .inactive`: Geçiş durumu.
- `scenePhase == .background`: Arka plan.

## State management stratejisi

| Durum | Araç |
|---|---|
| Tek view içi | `@State` |
| View hiyerarşisi | `@Binding`, `@StateObject` |
| Uygulama geneli | `@EnvironmentObject`, `@Observable` (iOS 17+) |
| Paylaşılan servis | `actor` + `@Observable` veya Combine |
| Karmaşık state | TCA Store |

## Combine

- `@Published`: ObservableObject property.
- `sink`: Publisher'a abone ol.
- `store(in: &cancellables)`: İptal için.
- `throttle` / `debounce`: Event sıklığını azalt.
- `removeDuplicates`: Tekrar engelle.

## Accessibility

- `accessibilityLabel`: VoiceOver etiketi.
- `accessibilityHint`: Ek açıklama.
- `accessibilityIdentifier`: UI test için.
- `accessibilityHidden`: Dekoratif element.
- Dynamic Type: `@ScaledMetric`, `ToggTheme.text`.
- Dark Mode: `ToggTheme` renkleri.

## Preview

- `#Preview` (iOS 17+): hızlı iterasyon.
- Mock data provider.
- Preview verisi mock.

## Test edilebilirlik

- ViewModel'ler `ObservableObject` + protocol bağımlılıklar.
- UseCase'ler saf fonksiyonlar (input → output).
- Preview'lar için mock data provider.
- `#Preview` ile hızlı iterasyon.

## Kontrol listesi (yeni ekran)

1. [ ] View dosyası < 200 satır
2. [ ] İş mantığı ViewModel'de
3. [ ] Bağımlılıklar protocol ile enjekte ediliyor
4. [ ] Preview verisi mock
5. [ ] Dark mode / Dynamic Type test edildi
6. [ ] Accessibility label'lar eklendi
7. [ ] Navigation değeri Hashable
8. [ ] Test yazıldı (en az happy path)