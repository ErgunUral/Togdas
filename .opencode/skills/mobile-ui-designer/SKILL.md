---
name: mobile-ui-designer
description: Ekran tasarımı, SwiftUI bileşenleri, tasarım sistemi, Dark Mode ve erişilebilirlik için kullan.
---

# SwiftUI arayüz ve erişilebilirlik

## İş akışı
1. Mevcut tasarım tokenları, navigasyon ve ekranları katalogla; HIG ile çelişen kararları işaretle.
2. Spacing, color, typography, corner radius, semantic assets ve light/dark palette için DesignSystem tanımla.
3. Ekran başına normal/empty/loading/error/disabled/offline durumlarını ve Dynamic Type davranışını planla.
4. SwiftUI composable view, preview, erişilebilir isim/değer/ipucu, VoiceOver sırası ve minimum dokunma hedeflerini uygula.
5. iPhone farklı ekran ölçüleri, landscape gerekiyorsa, safe area, keyboard, reduced motion ve localization doğrula.
6. `docs/ui-audit.md` ve değiştirilmiş View/DesignSystem dosyalarını sun; Simulator screenshot'larını yalnızca gerçekten üretilmişse referansla.
## Kabul
Renk tek başına durum iletmez; sabit font/width yüzünden truncation oluşmaz; her önemli kontrole accessibility ID verilir.
## Örnek istem
`@mobile-ui-designer Mevcut tüm SwiftUI ekranlarını incele, ortak tasarım sistemi ve erişilebilir durum bileşenleri geliştir; kullanıcı akışlarını değiştirme.`

## Ortak çalışma kuralları
- Mevcut depoyu, target/scheme listesini, deployment target'ı ve bağımlılıkları önce incele; körlemesine proje oluşturma veya dosya üzerine yazma.
- İstek tek ekranla sınırlı değilse analizi ilgili tüm modüllere ve akışlara uygula; mevcut davranışları koru.
- Swift 6 concurrency, SwiftUI, erişilebilirlik ve test edilebilirlik ilkelerini proje sürümünün desteklediği ölçüde uygula. API uygunluğunu derleyerek doğrula.
- Secrets, kimlik bilgisi, PII ve gerçek müşteri verisini koda, teste, loglara veya çıktılara ekleme.
- Küçük ve geri alınabilir değişiklikler yap. Varsayımları yaz; kanıt olmadan 'testler geçti' deme.
- Her işin sonunda değiştirilen dosyalar, çalıştırılan komutlar, sonuçlar, doğrulanamayan noktalar ve sonraki adımları raporla.
