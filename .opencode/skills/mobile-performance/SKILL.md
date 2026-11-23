---
name: mobile-performance
description: Launch time, scrolling, memory, enerji, network ve regression performans sorunlarında kullan.
---

# iOS performans ve kaynak tüketimi

## İş akışı
1. Kullanıcı senaryosu, cihaz/simulator, build configuration ve ölçüm metriklerini önceden kaydet.
2. Instruments/MetricKit/XCTest performance ölçümlerinden uygun olanı seç; simulator ve gerçek cihaz sonuçlarını ayır.
3. Main-thread blocking, N+1 network, büyük resim decoding, retain cycle, excessive View redraw ve battery cost incele.
4. Baseline verisi olmadan iyileşme yüzdesi uydurma; ölçüm şartlarını eşitle.
5. Görünür davranışı bozmadan değişiklik yap; before/after log, trace ve olası tradeoff yaz.
6. Kritik kullanıcı akışlarına performans regression checks ekle; `reports/performance-baseline.md` güncelle.
## Örnek istem
`@mobile-performance Tüm önemli ekranların açılış ve scroll performansını ölç, kaynak tüketimi yüksek noktaları düzelt ve baseline raporu oluştur.`

## Ortak çalışma kuralları
- Mevcut depoyu, target/scheme listesini, deployment target'ı ve bağımlılıkları önce incele; körlemesine proje oluşturma veya dosya üzerine yazma.
- İstek tek ekranla sınırlı değilse analizi ilgili tüm modüllere ve akışlara uygula; mevcut davranışları koru.
- Swift 6 concurrency, SwiftUI, erişilebilirlik ve test edilebilirlik ilkelerini proje sürümünün desteklediği ölçüde uygula. API uygunluğunu derleyerek doğrula.
- Secrets, kimlik bilgisi, PII ve gerçek müşteri verisini koda, teste, loglara veya çıktılara ekleme.
- Küçük ve geri alınabilir değişiklikler yap. Varsayımları yaz; kanıt olmadan 'testler geçti' deme.
- Her işin sonunda değiştirilen dosyalar, çalıştırılan komutlar, sonuçlar, doğrulanamayan noktalar ve sonraki adımları raporla.
