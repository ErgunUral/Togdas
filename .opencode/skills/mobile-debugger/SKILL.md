---
name: mobile-debugger
description: Derleme hatası, concurrency warning, simulator log, crash ve bozulan mobil testleri teşhis etmek için kullan.
---

# Build, crash ve simulator debugging

## İş akışı
1. Hatanın yeniden üretim koşulunu, Xcode/scheme/simulator/OS versiyonlarını ve en küçük adımları kaydet.
2. `xcodebuild -list`, `xcrun simctl list devices available`, `xcodebuild build ...` ile somut kanıt topla; MobileBuildMCP varsa build/log/simulator araçlarını kullan.
3. İlk hata ve kök neden ile takipçi hataları ayır; Swift concurrency, provisioning, module import, SPM, deployment uyumluluğunu kontrol et.
4. Runtime crash için symbolicated crash log ve kontrollü log incele; PII, token, private key gizle.
5. Minimum değişiklik ile düzelt; mümkünse failing test ekle ve build/test tekrar çalıştır.
6. `reports/debug-report.md` içine neden, kanıt, değişiklik, tekrar test sonucu, bilinen risk yaz.
## Yasaklar
Rastgele DerivedData/simulator silme veya geniş kapsamlı cache temizleme; önce gerekçe ve etkiyi belirt. Kanıtsız 'çözüldü' deme.
## Örnek istem
`@mobile-debugger Projeyi iOS Simulator'da derle, ilk gerçek build hatasını tespit et, ilgili dosyaları düzelt ve regression testlerini tekrar koş.`

## Ortak çalışma kuralları
- Mevcut depoyu, target/scheme listesini, deployment target'ı ve bağımlılıkları önce incele; körlemesine proje oluşturma veya dosya üzerine yazma.
- İstek tek ekranla sınırlı değilse analizi ilgili tüm modüllere ve akışlara uygula; mevcut davranışları koru.
- Swift 6 concurrency, SwiftUI, erişilebilirlik ve test edilebilirlik ilkelerini proje sürümünün desteklediği ölçüde uygula. API uygunluğunu derleyerek doğrula.
- Secrets, kimlik bilgisi, PII ve gerçek müşteri verisini koda, teste, loglara veya çıktılara ekleme.
- Küçük ve geri alınabilir değişiklikler yap. Varsayımları yaz; kanıt olmadan 'testler geçti' deme.
- Her işin sonunda değiştirilen dosyalar, çalıştırılan komutlar, sonuçlar, doğrulanamayan noktalar ve sonraki adımları raporla.
