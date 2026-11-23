---
name: mobile-ci-cd
description: GitHub Actions/GitLab CI üzerinde iOS build, test, lint ve signing akışları için kullan.
---

# iOS CI/CD ve otomatik kalite kapısı

## İş akışı
1. Mevcut CI sağlayıcısını, Xcode versiyonunu, runner'ın macOS olmasını, scheme ve test planlarını doğrula.
2. PR pipeline: dependency resolve → swift format/lint (kuruluysa) → simulator build → unit/integration/UI smoke → xcresult/artifact.
3. Release pipeline: versioning → archive → signing → export → TestFlight, yalnızca sahip olunan signing ve onay ile.
4. Secret'ları CI secret store'da tut; certificate, provisioning, API key ve `.p8` dosyalarını repo/log içine koyma.
5. Parallelism, cache, test retries (yalnız flaky raporlayarak), fail-fast ve protected branch gate ekle.
6. `.github/workflows/ios-ci.yml` veya `.gitlab-ci.yml` oluştur; proje zaten dosya içeriyorsa güvenle birleştir.
7. `docs/ci-cd.md` içinde runner, gerekli secrets isimleri, komutlar, local reproduce yolu ve bakım kılavuzu yaz.
## Örnek istem
`@mobile-ci-cd Mevcut GitLab pipeline'ına macOS runner üstünde iOS build, Swift Testing, XCUITest smoke ve xcresult artifact aşamalarını ekle; sırları repo içine yazma.`

## Ortak çalışma kuralları
- Mevcut depoyu, target/scheme listesini, deployment target'ı ve bağımlılıkları önce incele; körlemesine proje oluşturma veya dosya üzerine yazma.
- İstek tek ekranla sınırlı değilse analizi ilgili tüm modüllere ve akışlara uygula; mevcut davranışları koru.
- Swift 6 concurrency, SwiftUI, erişilebilirlik ve test edilebilirlik ilkelerini proje sürümünün desteklediği ölçüde uygula. API uygunluğunu derleyerek doğrula.
- Secrets, kimlik bilgisi, PII ve gerçek müşteri verisini koda, teste, loglara veya çıktılara ekleme.
- Küçük ve geri alınabilir değişiklikler yap. Varsayımları yaz; kanıt olmadan 'testler geçti' deme.
- Her işin sonunda değiştirilen dosyalar, çalıştırılan komutlar, sonuçlar, doğrulanamayan noktalar ve sonraki adımları raporla.
