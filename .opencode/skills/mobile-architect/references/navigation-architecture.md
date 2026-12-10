# Navigation architecture

## NavigationStack + değer tabanlı (iOS 16+)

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

## Deep linking

```swift
.onOpenURL { url in
    if let route = Route(url: url) { path.append(route) }
}
```

## Navigation kuralları

1. Route enum `Hashable` olmalı.
2. `NavigationPath` ile programatik navigasyon.
3. Deep link ile route parse.
4. Sheet ve navigation destination ayrımı.
5. Modal presentation için `sheet`, push için `navigationDestination`.

## Toqdas navigation yapısı

- `DashboardView`: tab bar (Araç/Enerji/Bakım/Hesap).
- Sheets: VoiceSheet, CommandView, KeyDiscovery, ProximityCalibration, ScenarioGuide, QuickStart, Discovery, DesignPreview, FirstRun.
- Navigation destinations: VehicleDetail, ServiceView, DriveExperience, ChargingStations.
- Deep links: `toqdas://command`, `superapp://callback`.

## Sheet yönetimi

Sheet'ler `@State` ile yönetilir:

```swift
@State var showCommands = false
@State var showDetail = false
```

Sheet modifier'ları view body'sine eklenir:

```swift
.sheet(isPresented: $showCommands) {
    CommandView(...)
}
```

## Navigation ve state

- Navigation state `@State` ile.
- Deep link route parse.
- Sheet dismissal callback.
- Navigation destination binding.

## watchOS navigation

- watchOS'ta `NavigationStack` desteklenir.
- Complication'dan deep link.
- Watch app'te modal presentation.

## Navigation test

- UI test ile navigasyon akışı.
- Deep link test.
- Back button test.
- Sheet dismissal test.