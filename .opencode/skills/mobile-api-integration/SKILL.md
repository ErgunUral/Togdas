---
name: mobile-api-integration
description: URLSession API entegrasyonu, DTO, retry, pagination, caching, offline davranışı için kullan.
---

# API, transport ve veri katmanı

## İş akışı
1. Var olan OpenAPI/Swagger, endpoint listesi, header, auth ve response/error sözleşmesini incele; uydurma endpoint yazma.
2. `HTTPClient` protokolü, URLSession implementasyonu, endpoint request builder ve typed DTO/decode katmanı oluştur.
3. Status code, validation, timeout, cancellation, 401/403, 429, 5xx, idempotency ve response boş gövde durumlarını modelle.
4. Retry yalnızca güvenli/idempotent işlemlerde backoff ve jitter ile uygula; ödeme çağrılarını otomatik tekrar etme.
5. HTTPS/ATS, sertifika kuralları, token redaction, Keychain erişimi ve log sanitization uygula.
6. URLProtocol stub ile test yaz; loading/empty/error/offline UI durumlarını feature'a bağla.
7. `docs/api-matrix.md` oluştur: method/path, model, auth, status, retry, test ID.
## Örnek istem
`@mobile-api-integration Projedeki bütün API çağrılarını tara; servisleri test edilebilir URLSession katmanına geçir, hata ve yetkilendirme matrisi ile mock testlerini oluştur.`

## Ortak çalışma kuralları
- Mevcut depoyu, target/scheme listesini, deployment target'ı ve bağımlılıkları önce incele; körlemesine proje oluşturma veya dosya üzerine yazma.
- İstek tek ekranla sınırlı değilse analizi ilgili tüm modüllere ve akışlara uygula; mevcut davranışları koru.
- Swift 6 concurrency, SwiftUI, erişilebilirlik ve test edilebilirlik ilkelerini proje sürümünün desteklediği ölçüde uygula. API uygunluğunu derleyerek doğrula.
- Secrets, kimlik bilgisi, PII ve gerçek müşteri verisini koda, teste, loglara veya çıktılara ekleme.
- Küçük ve geri alınabilir değişiklikler yap. Varsayımları yaz; kanıt olmadan 'testler geçti' deme.
- Her işin sonunda değiştirilen dosyalar, çalıştırılan komutlar, sonuçlar, doğrulanamayan noktalar ve sonraki adımları raporla.
