# iOS SwiftUI OpenCode proje kuralları

- Swift/SwiftUI native iOS projesidir. Önce mevcut Xcode workspace/project, scheme, target ve testleri incele.
- Değişiklikleri **tüm ilgili feature modüllerine** uygula; yalnız giriş ekranına veya tek bir örneğe daraltma.
- `@mobile-planner` → `@mobile-architect` → `@mobile-generator` → `@mobile-test-generator` → `@mobile-debugger` → `@mobile-ci-cd` akışı temel referanstır.
- Güvenlik, erişilebilirlik, hata/empty/offline durumları ve test izlenebilirliği tamamlanmadan iş bitmiş sayılmaz.
- Çalıştırılmayan testleri geçti diye raporlama. Her oturum sonunda değişen dosyalar, gerçek komutlar ve sonuçları yaz.
- Üretim verisiyle gerçek para transferi, production API, TestFlight upload veya App Store release yapma; açık onay gereklidir.
- Teknoloji seçimlerini projede mevcut minimum deployment target ve Xcode sürümüne göre doğrula.
