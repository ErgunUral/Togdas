---
name: mobile-navigation
description: SwiftUI navigation, auth gating, tab koordinasyonu, universal link ve deep link süreçleri için kullan.
---

# Navigation ve deep link

## İş akışı
1. Tüm tab/stack/sheet/fullScreenCover geçişlerini mevcut koddan çıkar; `specs/screen-map.md` ile karşılaştır.
2. Typed route enum ve route→destination eşlemesini feature seviyesinde kur; URL parsing için doğrulanmış route tablosu kullan.
3. Auth-gated deep link'i oturumdan sonra güvenle devam ettir; expired/invalid link fallback oluştur.
4. Back navigation, state restoration, sheet dismissal, nested NavigationStack ve cold/warm launch durumlarını test et.
5. Universal links için gerekli Associated Domains ve AASA dağıtımını yalnızca gerçekten tanımlı domain ile yapılandır; URL uydurma.
6. UI tests ile giriş, geri, yeniden açılış, link ve yetkisiz durumlarını doğrula.
## Teslim
`docs/navigation-map.md`, route kodları, ilişkili XCUITest senaryoları.
## Örnek istem
`@mobile-navigation Tüm uygulamanın tab, stack ve modal geçişlerini haritalandır; deep link, oturum süresi dolması ve cold start akışları için testleri de üret.`

## Ortak çalışma kuralları
- Mevcut depoyu, target/scheme listesini, deployment target'ı ve bağımlılıkları önce incele; körlemesine proje oluşturma veya dosya üzerine yazma.
- İstek tek ekranla sınırlı değilse analizi ilgili tüm modüllere ve akışlara uygula; mevcut davranışları koru.
- Swift 6 concurrency, SwiftUI, erişilebilirlik ve test edilebilirlik ilkelerini proje sürümünün desteklediği ölçüde uygula. API uygunluğunu derleyerek doğrula.
- Secrets, kimlik bilgisi, PII ve gerçek müşteri verisini koda, teste, loglara veya çıktılara ekleme.
- Küçük ve geri alınabilir değişiklikler yap. Varsayımları yaz; kanıt olmadan 'testler geçti' deme.
- Her işin sonunda değiştirilen dosyalar, çalıştırılan komutlar, sonuçlar, doğrulanamayan noktalar ve sonraki adımları raporla.
