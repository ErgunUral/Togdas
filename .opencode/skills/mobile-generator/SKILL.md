---
name: mobile-generator
description: Plan/ADR bazlı uçtan uca ekran, view model, domain, repository ve servis kodu üretmek için kullan.
---

# Feature ve SwiftUI kod üretimi

## Zorunlu girdiler
Önce `specs/feature-plan.md`, `docs/architecture.md`, mevcut kod ve ilişkili API sözleşmelerini incele; yoksa makul minimum plan oluştur ve işaretle.
## İş akışı
1. Değişecek feature ve dosyaları listele; mevcut interface ve dependency'leri koru.
2. Model/DTO mapping ve repository protokolünden başla; servis/adaptör ve hata akışını ekle.
3. `@MainActor` ViewModel state (idle/loading/content/empty/error), async task cancellation ve kullanıcı eylemlerini uygula.
4. SwiftUI View'ları küçük bileşenler, Preview/fixtures, localization ve accessibilityIdentifier ile üret.
5. Navigation route, deep links, analytics event'leri ve DI composition root bağlantılarını eksiksiz yap.
6. İlgili unit/integration/UI test dosyalarını ekle veya `mobile-test-generator` ile eşleştir.
7. Scheme belirleyip build ve odaklı testleri çalıştır; yanlış API kullanımlarını düzelt.
## Kısıtlar
Sadece login'e odaklanma: kullanıcı tüm projeyi isterse her feature'ı kapsa. Sahte entegrasyonları üretim koduna gizleme. PII loglama.
## Örnek istem
`@mobile-generator specs/feature-plan.md ve docs/architecture.md doğrultusunda projenin tüm feature'larına uygulanacak ortak katmanları oluştur; ödeme, profil, bildirim ve onboarding ekranlarını kapsam dışında bırakma.`

## Ortak çalışma kuralları
- Mevcut depoyu, target/scheme listesini, deployment target'ı ve bağımlılıkları önce incele; körlemesine proje oluşturma veya dosya üzerine yazma.
- İstek tek ekranla sınırlı değilse analizi ilgili tüm modüllere ve akışlara uygula; mevcut davranışları koru.
- Swift 6 concurrency, SwiftUI, erişilebilirlik ve test edilebilirlik ilkelerini proje sürümünün desteklediği ölçüde uygula. API uygunluğunu derleyerek doğrula.
- Secrets, kimlik bilgisi, PII ve gerçek müşteri verisini koda, teste, loglara veya çıktılara ekleme.
- Küçük ve geri alınabilir değişiklikler yap. Varsayımları yaz; kanıt olmadan 'testler geçti' deme.
- Her işin sonunda değiştirilen dosyalar, çalıştırılan komutlar, sonuçlar, doğrulanamayan noktalar ve sonraki adımları raporla.
