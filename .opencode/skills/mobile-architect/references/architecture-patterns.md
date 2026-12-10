# Mimari kalıplar

## Kullanılabilir kalıplar

- **MVC:** Basit UI için. View-Controller ağırlıklı. Test edilebilirlik düşük.
- **MVVM:** SwiftUI için standart. View, ViewModel, Model. Test edilebilir.
- **MVVM-C:** MVVM + Coordinator. Navigation soyutlaması. Büyük uygulamalar.
- **Clean Architecture:** Domain merkezli. Bağımlılık yönü Presentation → Domain ← Data.
- **Hexagonal Architecture:** Port-Adapter. Test edilebilir, bağımsız domain.
- **Modular Architecture:** SPM modülleri. Bağımlılık kuralları.
- **Feature-Based Architecture:** Feature başına modül. Yatay kesim.
- **Repository Pattern:** Veri erişim soyutlaması. Local/Remote source.
- **Coordinator Pattern:** Navigation soyutlaması. Deep link.
- **Protocol-Oriented Programming:** Swift idiomu. Test edilebilir mock.
- **Dependency Injection:** Protocol tabanlı. Environment key.
- **Unidirectional Data Flow:** State → Action → Reducer → Effect.
- **TCA:** Composable Architecture. Tek yönlü veri akışı.
- **Event-Driven Architecture:** Event bus. Loose coupling.
- **State Machine Architecture:** Karmaşık iş akışları. Guard ve transition.

## Seçim kriterleri

| Kriter | Değerlendirme |
|---|---|
| Proje büyüklüğü | Küçük → MVVM, Büyük → Clean/Modular |
| Ekip büyüklüğü | Tek → MVVM, Ekip → Modular |
| Test edilebilirlik | Kritik → Clean/Hexagonal |
| Navigation karmaşıklığı | Yüksek → Coordinator/MVVM-C |
| State karmaşıklığı | Yüksek → State Machine/TCA |
| Performans | Kritik → MVP/Modular |

## Anti-pattern'ler

- **God View:** 1000+ satır view. Çözüm: alt view'lere böl.
- **Massive ViewModel:** İş mantığı + UI mantığı karışık. Çözüm: UseCase.
- **Shared mutable state:** Global state. Çözüm: actor, @Observable.
- **Singleton abuse:** `shared` instance. Çözüm: DI.
- **Force unwrap:** Crash riski. Çözüm: guard let, if let.
- **DispatchQueue.main.async:** SwiftUI'da @MainActor kullan.
- **Circular dependency:** Modül döngüsü. Çözüm: protocol abstraction.
- **Overengineering:** Gereksiz abstraction. Çözüm: YAGNI.
- **Underengineering:** Abstraction eksik. Çözüm: protocol ekle.

## Toqdas mevcut mimarisi

Modüler monolit. `Core/` SPM testli çekirdek. `App/` SwiftUI. `Watch/` ve `Widget/` salt gösterim. `Shared/WatchLink.swift` WCSession kanalı.

Bağımlılık yönü: App/Watch/Widget → Core. Watch araca BLE açmaz. Komut iPhone üzerinden gider.

Güçlü yönler: Core SPM test edilebilir, protocol tabanlı mock, guard mekanizmaları, diagnostic logging.

İyileştirme alanları: View-ViewModel sınırları, modül bağımlılık kuralları, ADR kayıtları.