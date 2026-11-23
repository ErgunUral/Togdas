---
name: mobile-architect
description: iOS modüler mimari, katmanlar, dependency injection, concurrency ve proje ölçekleme kararlarında kullan.
---

# SwiftUI uygulama mimarisi

## İş akışı
1. Xcode project/workspace, scheme, target, package ve kaynak klasörlerini tespit et; var olan mimariyi yaz.
2. Platform ve minimum iOS versiyonuna göre SwiftUI + MVVM veya ihtiyaç varsa Clean Architecture seçimini ADR ile gerekçelendir; gereksiz soyutlamayı engelle.
3. `App`, `Core` (Networking/Security/Persistence/DesignSystem), `Features` (her özellik Presentation/Domain/Data) ve test hedefleri için hedef klasör haritası hazırla.
4. Dependency injection protokolleri, `@MainActor` UI state, actor izolasyonu, `async/await`, cancellation ve hataları netleştir.
5. NavigationStack/NavigationPath sahipliği, deep links, app lifecycle ve offline veri tutarlılığına karar ver.
6. `docs/architecture.md` ve `docs/adr/0001-architecture.md` yaz; refactor'ı mümkünse küçük PR aşamalarına ayır.
## Doğrulama
Döngüsel bağımlılık, UI'dan network doğrudan çağrısı, zor test edilen singleton ve actor izolasyonu ihlali bırakma.
## Örnek istem
`@mobile-architect Mevcut SwiftUI uygulamasını incele; bütün feature'lar için tutarlı MVVM ve DI mimarisi tasarla, ADR üret; mevcut projeyi kırmadan geçiş planı çıkar.`

## Ortak çalışma kuralları
- Mevcut depoyu, target/scheme listesini, deployment target'ı ve bağımlılıkları önce incele; körlemesine proje oluşturma veya dosya üzerine yazma.
- İstek tek ekranla sınırlı değilse analizi ilgili tüm modüllere ve akışlara uygula; mevcut davranışları koru.
- Swift 6 concurrency, SwiftUI, erişilebilirlik ve test edilebilirlik ilkelerini proje sürümünün desteklediği ölçüde uygula. API uygunluğunu derleyerek doğrula.
- Secrets, kimlik bilgisi, PII ve gerçek müşteri verisini koda, teste, loglara veya çıktılara ekleme.
- Küçük ve geri alınabilir değişiklikler yap. Varsayımları yaz; kanıt olmadan 'testler geçti' deme.
- Her işin sonunda değiştirilen dosyalar, çalıştırılan komutlar, sonuçlar, doğrulanamayan noktalar ve sonraki adımları raporla.
