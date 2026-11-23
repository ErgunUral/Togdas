---
name: mobile-state-management
description: State sahipliği, observation, cache, async loading ve feature state sorunlarında kullan.
---

# SwiftUI state ve veri akışı

## İş akışı
1. iOS deployment target ve Observation kullanım uygunluğunu doğrula; projeye uygun `@Observable` veya ObservableObject yaklaşımını seç.
2. View-local ephemeral state, shared app state, persisted state ve server state sınırlarını belgeye dök.
3. ViewModel'i MainActor uyumlu tut; Task iptali, duplicate request, race ve stale response sorunlarını ele al.
4. Tek yönlü veri akışı; loading/content/empty/error/refresh state ve form validation durumlarını uygula.
5. Token veya PII'yi `UserDefaults` içinde tutma; secure storage ile ayrıştır.
6. State transition table ve deterministic unit testler oluştur.
## Örnek istem
`@mobile-state-management Uygulamanın tüm feature state akışlarını incele, yarış durumlarını düzelt, her ViewModel için state geçiş testleri oluştur.`

## Ortak çalışma kuralları
- Mevcut depoyu, target/scheme listesini, deployment target'ı ve bağımlılıkları önce incele; körlemesine proje oluşturma veya dosya üzerine yazma.
- İstek tek ekranla sınırlı değilse analizi ilgili tüm modüllere ve akışlara uygula; mevcut davranışları koru.
- Swift 6 concurrency, SwiftUI, erişilebilirlik ve test edilebilirlik ilkelerini proje sürümünün desteklediği ölçüde uygula. API uygunluğunu derleyerek doğrula.
- Secrets, kimlik bilgisi, PII ve gerçek müşteri verisini koda, teste, loglara veya çıktılara ekleme.
- Küçük ve geri alınabilir değişiklikler yap. Varsayımları yaz; kanıt olmadan 'testler geçti' deme.
- Her işin sonunda değiştirilen dosyalar, çalıştırılan komutlar, sonuçlar, doğrulanamayan noktalar ve sonraki adımları raporla.
