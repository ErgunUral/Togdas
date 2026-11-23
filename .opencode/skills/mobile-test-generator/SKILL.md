---
name: mobile-test-generator
description: Unit, integration, UI, regression/smoke, erişilebilirlik ve risk bazlı mobil test otomasyonu için kullan.
---

# Swift Testing ve XCUITest testleri

## İş akışı
1. `specs/traceability.md` ve mevcut test targetlarını keşfet; tüm feature'ları test matrisiyle eşleştir.
2. Pure domain/ViewModel unit testlerinde proje uygunsa Swift Testing `@Test`, `#expect`; mevcut XCTest testlerini gereksiz yere dönüştürme.
3. UI otomasyonunu XCTest/XCUITest ile yap: Page Object/Screen Object, deterministik erişilebilirlik ID, `waitForExistence`, test launch arguments.
4. API entegrasyonlarında URLProtocol/mock transport kullan; gerçek ödeme, prod kullanıcı ve production backend'e test göndermeyi yasakla.
5. Smoke/regression/negative/offline/permissions/accessibility ve session-expiry setleri oluştur; acceptance ID ile test adını eşleştir.
6. Testler deterministik olsun: açık fixture, state reset, bağımsız test, timeout, animasyon ve simulator farklılıklarına dayanıklılık.
7. İlgili scheme ve simulator ile `xcodebuild test -project <PROJECT>.xcodeproj -scheme <SCHEME> -destination 'platform=iOS Simulator,name=<SIMULATOR>' -resultBundlePath .artifacts/TestResults.xcresult` çalıştır; placeholderları doğrulanmış değerlerle değiştir.
8. Başarı/başarısızlık sayısı, flaky adayları, `.xcresult` ve kapsanmayan gereksinimleri raporla. Test yoksa başarı iddiası kurma.
## Teslim
`Tests/Unit`, `Tests/Integration`, `Tests/UI`, `specs/test-matrix.md`, `reports/test-summary.md` (klasörler mevcut projeye uyarlanır).
## Örnek istem
`@mobile-test-generator Bütün iOS feature'larını kapsayan smoke/regression matrisi oluştur; Swift Testing unit, URLProtocol integration ve XCUITest Page Object senaryolarını doğrudan projeye kaydet.`

## Ortak çalışma kuralları
- Mevcut depoyu, target/scheme listesini, deployment target'ı ve bağımlılıkları önce incele; körlemesine proje oluşturma veya dosya üzerine yazma.
- İstek tek ekranla sınırlı değilse analizi ilgili tüm modüllere ve akışlara uygula; mevcut davranışları koru.
- Swift 6 concurrency, SwiftUI, erişilebilirlik ve test edilebilirlik ilkelerini proje sürümünün desteklediği ölçüde uygula. API uygunluğunu derleyerek doğrula.
- Secrets, kimlik bilgisi, PII ve gerçek müşteri verisini koda, teste, loglara veya çıktılara ekleme.
- Küçük ve geri alınabilir değişiklikler yap. Varsayımları yaz; kanıt olmadan 'testler geçti' deme.
- Her işin sonunda değiştirilen dosyalar, çalıştırılan komutlar, sonuçlar, doğrulanamayan noktalar ve sonraki adımları raporla.
