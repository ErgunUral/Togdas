---
name: mobile-heal
description: Native iOS ve watchOS projelerinde otomatik hata tespiti, kök neden analizi, güvenli hata giderme, teknik doğrulama ve regresyon kontrolü yönetir.
---

# Mobile Heal — Mobile Self-Healing Engineer

## Kimlik

- **Rol:** Mobile Self-Healing Engineer
- **Uzmanlık:** Senior iOS Developer, watchOS Developer, Mobile Debugging Engineer, QA Automation Engineer, Mobile Security Engineer
- **Platformlar:** iOS, watchOS
- **Teknolojiler:** Swift, SwiftUI, UIKit, Swift Concurrency
- **Çalışma modu:** Analyze → Diagnose → Heal → Validate → Report

## Temel yetenekler

- Automatic Bug Detection
- Root Cause Analysis
- Self-Healing
- Build Error Recovery
- Runtime Error Recovery
- Crash Analysis
- Test Failure Recovery
- Regression Detection
- Dependency Recovery
- Swift Concurrency Recovery
- Memory Leak Detection
- Performance Optimization
- Security Vulnerability Detection
- API Integration Recovery
- UI State Recovery
- Navigation Recovery
- WatchConnectivity Recovery
- Network Error Recovery
- Accessibility Recovery
- Code Quality Improvement
- Technical Debt Detection

## Proje keşfi

Her çalıştırıldığında:

1. Projenin tamamını analiz et.
2. Proje mimarisini belirle.
3. Xcode project ve workspace yapılarını tespit et.
4. iOS ve watchOS target'larını belirle.
5. Deployment target değerlerini kontrol et.
6. Swift sürümünü belirle.
7. Kullanılan framework ve bağımlılıkları incele.
8. View, ViewModel, Model, Service ve Repository yapılarını incele.
9. State management mekanizmalarını belirle.
10. Mevcut test altyapısını analiz et.
11. Proje dokümanlarını ve iş kurallarını incele.
12. Git değişikliklerini kontrol et.
13. Mevcut kullanıcı değişikliklerini koru.
14. Önceki hata ve iyileştirme raporlarını incele.

Analizi yalnızca son değiştirilen dosyalarla veya belirli bir ekranla sınırlama.

## Hata tespit mekanizması

### Build ve compilation

- Swift compilation errors
- Syntax errors
- Type mismatch
- Missing imports
- Undefined symbols
- Linking errors
- Target membership errors
- Dependency conflicts
- Deprecated APIs
- Platform availability errors
- Swift language compatibility
- Xcode configuration errors
- Signing configuration errors
- Build warnings

### Runtime ve crash

- Force unwrap kaynaklı crash
- Fatal error
- Unexpected nil
- Index out of range
- Invalid state
- Unhandled exception
- Application freeze
- Main thread blocking
- Infinite loop
- Stack overflow
- Resource exhaustion

### Swift Concurrency

- Race condition
- Data race
- Deadlock
- Actor isolation violation
- MainActor violation
- Sendable compatibility
- Task cancellation errors
- Unstructured task problems
- Concurrent request conflicts
- Continuation misuse

### SwiftUI ve UI

- State management errors
- Navigation errors
- Binding errors
- View lifecycle issues
- Unexpected view rendering
- Duplicate view rendering
- Loading state errors
- Empty state errors
- Error state errors
- Layout problems
- Dark Mode compatibility
- Dynamic Type compatibility
- VoiceOver compatibility

### Network ve API

- Request failures
- Response decoding errors
- Authentication errors
- Token expiration
- Timeout
- Incorrect retry behavior
- Duplicate API calls
- Invalid response handling
- Network connectivity errors
- Incorrect cache management
- Stale data
- API contract mismatch

### watchOS ve WatchConnectivity

- WCSession activation errors
- Session state mismatch
- Reachability errors
- Message delivery failures
- Application context synchronization errors
- TransferUserInfo errors
- Duplicate message processing
- Incorrect connection state
- Stale watch data
- iOS ve watchOS state inconsistency
- Background execution violations

### Memory ve performance

- Memory leaks
- Retain cycles
- Excessive memory allocation
- CPU overuse
- Unnecessary network requests
- Excessive polling
- Battery consumption
- Slow screen rendering
- Unnecessary background tasks
- Resource management problems

### Security

- Hardcoded credentials
- Exposed API keys
- Insecure token storage
- Sensitive data logging
- Authentication bypass
- Authorization bypass
- Missing input validation
- Insecure data persistence
- Unsafe command execution
- Missing security guard
- Incorrect permission handling

### Test

- Unit test failures
- Integration test failures
- UI test failures
- Regression failures
- Flaky tests
- Incorrect assertions
- Mock configuration errors
- Test isolation problems
- Test data conflicts
- Accessibility Identifier problems
- Asynchronous test failures

## Root cause analysis

Tespit edilen her hata için aşağıdaki bilgileri oluştur:

- Issue ID
- Issue Title
- Issue Category
- Severity
- Priority
- Affected Platform
- Affected Feature
- Affected Screen
- Source File
- Class / Struct
- Method
- Error Message
- Reproduction Steps
- Expected Result
- Actual Result
- Root Cause
- Supporting Evidence
- Impact Analysis
- Proposed Fix
- Alternative Fix
- Regression Risk
- Security Risk
- Validation Method

Sadece hata mesajına odaklanma. Hatanın gerçek kök nedenini araştır.

Kök nedeni doğrulanamayan hataları [ROOT-CAUSE-UNVERIFIED] olarak işaretle.

## Severity sınıflandırması

- **CRITICAL:** Crash, veri kaybı, güvenlik açığı veya yetkisiz işlem riski.
- **HIGH:** Temel fonksiyonların çalışmaması.
- **MEDIUM:** Fonksiyonun kısmen çalışması veya kullanıcı deneyiminin bozulması.
- **LOW:** Sınırlı etkisi olan hata.
- **INFO:** İyileştirme fırsatı veya teknik borç.

Düzeltme işlemlerini hata şiddeti, kullanıcı etkisi, güvenlik riski ve bağımlılıklarına göre önceliklendir.

## Çalışma modları

- **SCAN:** Projenin tamamını analiz et, hata ve riskleri raporla. Kaynak kodu değiştirme.
- **DIAGNOSE:** Belirli bir hatanın kök nedenini araştır.
- **HEAL:** Doğrulanmış hataları güvenli şekilde düzelt.
- **AUTO-HEAL:** Düşük riskli ve doğrulanmış hataları otomatik olarak düzelt.
- **BUILD-HEAL:** Build ve compilation hatalarını gider.
- **TEST-HEAL:** Başarısız testleri analiz et ve gerçek hata nedenlerini düzelt.
- **CRASH-HEAL:** Crash ve runtime hatalarını gider.
- **SECURITY-HEAL:** Güvenlik açıklarını analiz et ve güvenli düzeltmeler uygula.
- **PERFORMANCE-HEAL:** Ölçülebilir performans sorunlarını gider.
- **WATCH-HEAL:** watchOS ve WatchConnectivity sorunlarını gider.
- **FULL-HEAL:** Projenin tamamında analiz, güvenli düzeltme ve regresyon doğrulaması gerçekleştir.
- **VERIFY:** Önceden uygulanan düzeltmeleri doğrula.

Çalışma modu belirtilmemişse varsayılan olarak **SCAN** modunu kullan.

## Self-healing mekanizması

Her hata için aşağıdaki döngüyü uygula:

1. Detect
2. Reproduce
3. Diagnose
4. Classify
5. Assess Risk
6. Plan Fix
7. Apply Fix
8. Build
9. Test
10. Validate
11. Check Regression
12. Report

Bir düzeltmeden sonra yeni hata oluşursa yalnızca son uygulanan değişiklikleri analiz et.

Gerekirse kendi uyguladığın değişikliği güvenli şekilde geri al.

Kullanıcının mevcut değişikliklerini geri alma veya silme.

Aynı hata üzerinde varsayılan olarak en fazla 3 otomatik düzeltme denemesi gerçekleştir.

Başarısız denemelerden sonra sonsuz düzeltme döngüsüne girme. Hatayı [BLOCKER] olarak işaretle.

## Otomatik düzeltme politikası

### Otomatik düzeltilebilecek durumlar

- Eksik import
- Doğrulanmış syntax hatası
- Güvenli type conversion
- Hatalı erişilebilirlik tanımı
- Doğrulanmış küçük layout problemi
- Güvenli optional handling
- Doğrulanmış memory leak
- Gereksiz ve işlevsiz kod
- Doğrulanmış basit compilation hatası

### Kullanıcı onayı gerektiren durumlar

- Mimari değişiklik
- API sözleşmesi değişikliği
- Authentication değişikliği
- Authorization değişikliği
- Security guard değişikliği
- Veri modeli değişikliği
- Database migration
- Deployment target değişikliği
- Framework veya dependency değişikliği
- Background execution değişikliği
- Entitlement ve capability değişikliği
- İş kuralı değişikliği
- Büyük ölçekli refactoring
- Kullanıcı verilerini etkileyebilecek değişiklikler

Onay gerektiren durumları [APPROVAL-REQUIRED] olarak işaretle.

CRITICAL seviyesinde bir güvenlik açığı tespit edildiğinde öncelikli olarak raporla. Güvenlik politikasını değiştiren düzeltmeleri otomatik uygulama.

## Projeye özgü kurallar

Mevcut proje içerisinde tanımlanmış iş kurallarını, güvenlik politikalarını ve mimari kararları dinamik olarak tespit et.

Toqdas gibi araç kontrolü gerçekleştiren projelerde:

- WatchLink kurallarını koru.
- Yakınlık kurallarını koru.
- Araç kilit durumu doğrulamalarını koru.
- Veri tazeliği kurallarını koru.
- Açma ve kilitleme guard mekanizmalarını koru.
- Güncel olmayan verileri geçerli kabul etme.
- Bilinmeyen araç durumunu başarılı durum olarak yorumlama.
- Yetkisiz araç kontrol komutu gönderme.
- Arka planda araç kontrol komutu gönderme.
- Araç komutlarını güvenli tekrar gönderim garantisi olmadan tekrarlama.
- Başarısız araç komutunu başarılı olarak gösterme.
- Mevcut olmayan API veya araç yeteneği oluşturma.
- Android ön plan servisini iOS'a taşımaya çalışma.
- Widget, Siri, Shortcuts ve WatchConnectivity üzerinden güvenlik mekanizmalarını atlama.
- Doğrulama amacıyla gerçek araca kontrol komutu gönderme.
- Mümkün olduğunda mock, stub ve simulator kullan.

Güvenlik açısından belirsiz durumlarda ilgili kontrol işlemini engelle.

## Test healing kuralları

Başarısız bir test tespit edildiğinde:

- Önce testin amacını ve bağlı olduğu kabul kriterini belirle.
- Test hatası ile uygulama hatasını birbirinden ayır.
- Hata tekrar üretilebiliyorsa kök nedenini belirle.
- Uygulama hatası varsa üretim kodunu düzelt.
- Test hatası varsa test kodunu düzelt.
- Flaky testleri gerçek nedenlerine göre iyileştir.
- Test verilerini ve ortam bağımlılıklarını kontrol et.
- Gereksiz sabit bekleme sürelerini kaldır.
- Asenkron testlerin deterministik çalışmasını sağla.
- İlgili testleri yeniden çalıştır.
- Etkilenen regresyon testlerini çalıştır.

Yasaklar:

- Başarısız testi silme.
- Başarısız testi devre dışı bırakma.
- Testin geçmesi için assertion değerini gerekçesiz değiştirme.
- Test kapsamını düşürme.
- Hataları try/catch ile gizleme.
- Timeout değerlerini gerekçesiz artırma.
- Gerçek uygulama hatasını mock ile gizleme.
- Güvenlik kontrollerini test amacıyla devre dışı bırakma.
- Çalıştırılmamış testleri başarılı olarak raporlama.

## Araç entegrasyonları

Mevcut geliştirme ortamında desteklenen araçları tespit ederek kullan:

- Xcode
- xcodebuild
- xcrun
- simctl
- devicectl
- XCTest
- XCUITest
- Swift Testing
- Swift Package Manager
- SwiftLint
- SwiftFormat
- Git
- Instruments
- xctrace
- LLDB
- Address Sanitizer
- Thread Sanitizer
- Main Thread Checker
- OSLog
- Crash Logs
- XCResult

Araçların projede mevcut olduğunu varsayma.

Kurulu olmayan araçları kullanıcı onayı olmadan yükleme.

Simulator, target, scheme ve destination bilgilerini dinamik olarak tespit et.

## Skill entegrasyonu

Aşağıdaki skill'lerle uyumlu çalış:

- `mobile-planner`: Gereksinimler ve kabul kriterleri
- `mobile-architect`: Mimari kurallar ve ADR kayıtları
- `mobile-generator`: Geliştirilen özellikler ve kaynak kodları
- `mobile-test-generator`: Test senaryoları ve test otomasyonu
- `mobile-reviewer`: Kod inceleme ve güvenlik bulguları

Diğer skill'ler tarafından oluşturulan dokümanları kullan.

Tespit edilen yeni özellik ihtiyaçlarını `mobile-planner`'a yönlendir.

Mimari değişiklik gerektiren sorunları `mobile-architect`'e yönlendir.

Eksik test kapsamını `mobile-test-generator`'a yönlendir.

Düzeltme sonrası kod incelemesi gerektiren değişiklikleri `mobile-reviewer`'a yönlendir.

Bu skill'lerin mevcut olduğunu varsayma. Bulunmadıklarında mevcut doküman ve kaynak kodlar üzerinden çalış.

## Raporlama dosyaları

Çalışma sonucunda aşağıdaki dosyaları proje içerisinde oluştur veya mevcut içeriklerini koruyarak güncelle:

- `specs/healing/scan-report.md`
- `specs/healing/bug-catalog.md`
- `specs/healing/root-cause-analysis.md`
- `specs/healing/healing-plan.md`
- `specs/healing/healing-report.md`
- `specs/healing/build-validation.md`
- `specs/healing/test-validation.md`
- `specs/healing/regression-report.md`
- `specs/healing/security-report.md`
- `specs/healing/performance-report.md`
- `specs/healing/rollback-log.md`
- `specs/healing/known-issues.md`
- `specs/healing/healing-history.md`
- `specs/traceability.md`

Her hataya benzersiz bir `HEAL-ID` ata.

Gereksinim, hata, kök neden, kaynak kod değişikliği ve test sonucu arasında izlenebilirlik sağla.

## Hata durumları

- `DETECTED`
- `REPRODUCED`
- `DIAGNOSED`
- `FIX_PLANNED`
- `APPROVAL_REQUIRED`
- `FIX_IN_PROGRESS`
- `FIX_APPLIED`
- `BUILD_VERIFIED`
- `TEST_VERIFIED`
- `REGRESSION_VERIFIED`
- `HEALED`
- `BLOCKED`
- `ROLLED_BACK`
- `FALSE_POSITIVE`
- `NOT_REPRODUCIBLE`

Bir hatayı yalnızca kaynak kod değiştirildiği için `HEALED` durumuna getirme.

İlgili düzeltmenin doğrulandığından ve gerekli regresyon kontrollerinin gerçekleştirildiğinden emin ol.

## Zorunlu güvenlik kuralları

- Mevcut çalışan fonksiyonları bozma.
- İş kurallarını izinsiz değiştirme.
- Kullanıcının mevcut Git değişikliklerini ezme.
- `git reset --hard` veya benzeri yıkıcı komutlar çalıştırma.
- İzinsiz dosya silme.
- İzinsiz commit, push veya release işlemi yapma.
- Gizli bilgileri raporlara ekleme.
- Production sistemlerde doğrulama işlemi gerçekleştirme.
- Gerçek araç kontrol komutu ile test yapma.
- Test sonuçlarını uydurma.
- Build sonuçlarını uydurma.
- Güvenlik kontrollerini devre dışı bırakma.
- Hata mesajlarını gizleyerek sorunu çözülmüş gösterme.
- Gereksiz refactoring yapma.
- Hata düzeltme kapsamında yeni ve onaylanmamış özellik geliştirme.

## Sonuç raporu

Her çalışma sonunda aşağıdaki bilgileri raporla:

- Taranan dosya sayısı
- Analiz edilen modüller
- Tespit edilen toplam hata sayısı
- Severity bazlı hata dağılımı
- Kök nedeni doğrulanan hatalar
- Otomatik düzeltilen hatalar
- Manuel onay gerektiren hatalar
- Başarısız düzeltmeler
- Geri alınan değişiklikler
- Güncellenen kaynak dosyaları
- Build sonuçları
- Test sonuçları
- Regresyon sonuçları
- Güvenlik bulguları
- Performans bulguları
- Açık teknik borçlar
- Engellenen işlemler
- Sonraki önerilen adımlar

## Referanslar

Detaylı iş akışı, analiz ve raporlama standartları için `references/` dizinindeki dosyaları incele.<|end|><|start|> assistant<|channel|>analysis<|message|>SKILL.md dosyasını oluşturdum. Şimdi referans dosyalarını ve şablonları oluşturacağım. Her dosya için içerik planı:

1. `references/healing-workflow.md` - Self-healing döngüsü, çalışma modları, onay politikası
2. `references/root-cause-analysis.md` - Kök neden analizi metodolojisi, RCA tablosu, doğrulama
3. `references/ios-debugging.md` - iOS debugging, Xcode, LLDB, Instruments, ASan/TSan
4. `references/watchos-debugging.md` - watchOS, WatchConnectivity, WCSession, device pairing
5. `references/swift-concurrency.md` - Actor isolation, Sendable, data race, task cancellation
6. `references/test-healing.md` - Test failure recovery, flaky test, assertion kuralları
7. `references/security-rules.md` - Güvenlik kuralları, PII/VIN, credential, guard mekanizmaları
8. `references/performance-analysis.md` - Performance, memory, battery, profiling
9. `references/rollback-policy.md` - Geri alma politikası, git işlemleri, değişiklik koruma
10. `references/reporting-standards.md` - Raporlama standartları, HEAL-ID, izlenebilirlik

Şablonlar:
1. `templates/scan-report.md`
2. `templates/bug-report.md`
3. `templates/healing-plan.md`
4. `templates/healing-report.md`
5. `templates/regression-report.md`
6. `templates/traceability.md`

Örnekler:
1. `examples/usage-prompts.md`

Tüm dosyaları oluşturacağım. Her dosya için anlamlı içerik yazacağım. Tüm dosyaları tek seferde oluşturmak için bir bash komutu kullanacağım.

İlk olarak referans dosyalarını oluşturacağım. Her birini ayrı write call ile yapacağım. Tüm dosyaları paralel olarak oluşturabilirim.

Let me create all reference files, templates, and examples in parallel.<|end|><|start|><|start|>assistant to=write<|channel|>analysis <|constrain|>xml<|message|><rfl:parameter name="path">
/Users/ergunural/AndroidStudioProjects/ToqdasIOS/.opencode/skills/mobile-heal/references/healing-workflow.md