# OpenCode için kopyalanabilir örnek promptlar

## 1 — Projeyi uçtan uca incele ve planla
```text
@mobile-planner Mevcut iOS SwiftUI repository'sinin tamamını tara. Onboarding, auth, ana ekran, profil, ödeme, bildirim ve mevcut diğer feature'ları envanterle. Tüm fonksiyonları kapsayacak şekilde specs/feature-plan.md, specs/screen-map.md, specs/traceability.md oluştur. Kabul kriterleri, negatif ve offline senaryoları ekle. Yalnız login senaryosuyla sınırlama.
```

## 2 — Mimari ve navigation
```text
@mobile-architect @mobile-navigation Mevcut planı baz al. SwiftUI MVVM, DI, async/await, feature modulizasyonu ve navigation/deep link haritasını tasarla. docs/architecture.md, docs/navigation-map.md ve docs/adr/0001-architecture.md üret. Mevcut çalışan özellikleri koru.
```

## 3 — Tüm feature'lar için geliştirme
```text
@mobile-generator @mobile-ui-designer @mobile-api-integration specs/feature-plan.md içindeki bütün feature'ları eksiksiz geliştir. Screen, ViewModel, repository, network, loading/error/empty/offline UI, accessibilityIdentifier, previews ve dependency injection bağlantılarını oluştur. Gerçek endpoint sözleşmesi yoksa uydurma; açık eksik olarak bildir.
```

## 4 — Kapsamlı test otomasyonu
```text
@mobile-test-generator specs/traceability.md içindeki bütün kabul kriterlerini testlerle eşleştir. Swift Testing unit tests, URLProtocol integration tests ve XCTest/XCUITest Screen Object testleri oluştur. Smoke/regression/negative/permissions/deep-link/offline setlerini yaz. Testleri projeye doğrudan kaydet, mümkünse simulator üzerinde çalıştır, raporu reports/test-summary.md içine yaz.
```

## 5 — Build-debug döngüsü
```text
@mobile-debugger Xcode project/scheme ve Simulator listesini keşfet. Uygulamayı build et, testleri çalıştır; gerçek hata varsa kök nedenini düzelt, yeniden build/test yap. reports/debug-report.md içine delilleri ve kalan riskleri yaz.
```

## 6 — Güvenlik, state ve performans
```text
@mobile-auth-security @mobile-state-management @mobile-performance Projenin tüm feature'larında token/keychain, concurrency, stale state, UI blocking, offline ve privacy risklerini denetle. Değişiklikleri testle doğrula, güvenlik ve performans raporu üret.
```

## 7 — GitLab pipeline
```text
@mobile-ci-cd Mevcut GitLab pipeline dosyasını kontrol et ve macOS runner üzerinde iOS Simulator build, Swift Testing, XCUITest smoke, .xcresult artifact ve secret-safe release hazırlığı ekle. Mevcut aşamaları bozma.
```

## 8 — TestFlight hazırlık
```text
@mobile-release-manager Uygulamanın TestFlight sürüm hazırlığını analiz et; privacy, version, signing, archive, crash, smoke/regression kanıtlarını kontrol edip release-readiness raporunu oluştur. Ben onay vermeden upload veya yayınlama yapma.
```
