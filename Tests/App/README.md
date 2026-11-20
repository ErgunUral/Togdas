# App Birim Test Target'ı (Xcode GUI ile oluşturulmalı)

## Oluşturma adımları
1. Xcode → File → New → Target → Unit Testing Bundle
2. Ad: `ToqdasAppTests`, Bundle ID: `com.toqdas.ios.dev.tests`
3. Test files bu dizine (`Tests/App/`) eklenir.

## Örnek test dosyası
`Tests/App/DashboardViewModelTests.swift` (oluşturulacak)

## Not
SPM (swift test) bu dizini derlemez; Xcode test target'ı gerekir.
