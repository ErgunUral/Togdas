---
name: mobile-auth-security
description: Login, OAuth/OIDC, Passkeys, biometrics, Keychain, threat-model ve güvenli mobil veri işleme için kullan.
---

# iOS kimlik doğrulama ve güvenlik

## İş akışı
1. Mevcut auth sağlayıcısı ve token yaşam döngüsünü analiz et; güvenlik tasarımını `docs/security-threat-model.md` içine yaz.
2. OAuth/OIDC varsa Authorization Code + PKCE, güvenli redirect, state/nonce doğrulama ve sistem tarayıcısı kullan; custom webview'da parola toplama.
3. Hassas tokenları Keychain'de uygun accessibility politikasında tut; refresh token rotasyonu, logout temizliği ve çoklu cihaz davranışı tasarla.
4. LocalAuthentication biometrics'i oturum açmanın sunucu kimlik doğrulamasının yerine geçirecek şekilde varsayma; fallback/lockout ele al.
5. ATS, privacy manifest, izin metinleri, screenshot/background privacy, log redaction, jailbreak varsayımı ve dependency audit kontrol et.
6. Oturum süresi dolması, 401 race, biometrics iptali, offline ve yetkisiz route testlerini üret.
7. Güvenlik veya ödeme akışında değişiklik yapıldıysa tehdit ve risk kabulü gerektiren noktaları açıkça raporla.
## Örnek istem
`@mobile-auth-security Proje genelinde token storage, session refresh, deep link gating, biometrics ve hassas log kullanımını denetle; bulgulara göre testli düzeltmeleri oluştur.`

## Ortak çalışma kuralları
- Mevcut depoyu, target/scheme listesini, deployment target'ı ve bağımlılıkları önce incele; körlemesine proje oluşturma veya dosya üzerine yazma.
- İstek tek ekranla sınırlı değilse analizi ilgili tüm modüllere ve akışlara uygula; mevcut davranışları koru.
- Swift 6 concurrency, SwiftUI, erişilebilirlik ve test edilebilirlik ilkelerini proje sürümünün desteklediği ölçüde uygula. API uygunluğunu derleyerek doğrula.
- Secrets, kimlik bilgisi, PII ve gerçek müşteri verisini koda, teste, loglara veya çıktılara ekleme.
- Küçük ve geri alınabilir değişiklikler yap. Varsayımları yaz; kanıt olmadan 'testler geçti' deme.
- Her işin sonunda değiştirilen dosyalar, çalıştırılan komutlar, sonuçlar, doğrulanamayan noktalar ve sonraki adımları raporla.
