# Modüler mimari

## Modül yapısı

```
Packages/
├── Core/          # Models, protocols, utilities
├── Networking/    # API client
├── Features/      # Feature modules
│   ├── Profile/
│   └── Settings/
└── DesignSystem/  # UI components, theme
```

## Modül bağımlılık kuralları

- Feature modülleri Core'a bağımlı, birbirine bağımlı değil.
- DesignSystem, Core'a bağımlı.
- App target tüm modülleri birleştirir.
- Circular dependency yasak.

## Toqdas modül yapısı

```
Core/              # SPM testli çekirdek (92 dosya)
├── Networking/    # ToggAPI, SessionStore
├── (root)         # Policy, Store, Model, UseCase
App/               # SwiftUI views (58 dosya)
├── Dashboard/     # Dashboard alt view'leri
Watch/             # Watch app (1 dosya)
Widget/            # Widget (1 dosya)
Shared/            # WatchLink, VehicleWidgetSnapshot
```

## Modül sınırları

Her modül için:

| Alan | Açıklama |
|---|---|
| Responsibility | Modülün sorumluluğu |
| Public Interface | Dışa açık API |
| Internal Components | İç bileşenler |
| Allowed Dependencies | İzin verilen bağımlılıklar |
| Forbidden Dependencies | Yasak bağımlılıklar |
| Data Ownership | Veri sahipliği |
| State Ownership | State sahipliği |
| Test Boundaries | Test sınırları |

## Bağımlılık kuralları

1. `Core` hiçbir App/Watch/Widget'a bağımlı değil.
2. `App` → `Core` bağımlı.
3. `Watch` → `Core` ve `Shared` bağımlı.
4. `Widget` → `Core` bağımlı.
5. `Shared` → `Core` bağımlı.
6. Circular dependency yasak.

## SPM modül yapısı (Core)

```swift
// Package.swift
targets: [
    .target(name: "ToqdasCore", dependencies: []),
    .testTarget(name: "ToqdasCoreTests", dependencies: ["ToqdasCore"], path: "Tests")
]
```

## Modül ekleme kuralı

Yeni modül eklerken:

1. `Package.swift`'e target ekle.
2. Bağımlılık yönünü kontrol et.
3. Test target ekle.
4. Build ve test doğrula.
5. ADR kaydı oluştur.

## Büyük ölçekli refactoring

- Aşamalı geçiş (Big Bang yasak).
- Her adımda build ve test çalıştır.
- Geri alınabilir değişiklikler.
- Kullanıcı onayı gerekli.

## Modül bağımlılık diyagramı

```mermaid
graph TD
    App --> Core
    Watch --> Core
    Watch --> Shared
    Widget --> Core
    Shared --> Core
    Core --> Foundation
```