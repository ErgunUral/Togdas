# Araç entegrasyonları

| Araç | Amaç | Kurulum / kontrol |
|---|---|---|
| Xcode + xcodebuild | Build, test, archive | `xcodebuild -version`, `xcodebuild -list` |
| iOS Simulator + simctl | Simulator lifecycle ve cihazlar | `xcrun simctl list devices available` |
| Swift Testing | Unit ve model tests | Xcode test target içinde `import Testing` |
| XCTest / XCUITest | UI otomasyonu | Xcode UI test target ve `XCUIApplication()` |
| URLProtocol stubs | API integration testleri | Mock transport, production endpoint yok |
| MobileBuildMCP | OpenCode üzerinden Xcode/Simulator işlemleri | `opencode.json` içinde varsayılan disabled MCP; enable etmeden önce güvenilirliği doğrula |
| SwiftLint / swift-format | Statik kalite | Proje politikası, plugin veya brew kurulumuna göre |
| GitLab CI / GitHub Actions | macOS build/test quality gate | macOS runner + Xcode, signing secrets CI vault |
| Fastlane (isteğe bağlı) | TestFlight ve release otomasyonu | Apple API key secret vault; açık yayın onayı |
| Instruments / MetricKit | Performans ve stabilite | Xcode Instruments; gerçek cihaz ölçümü önerilir |

## MobileBuildMCP aktivasyonu
1. Node.js/npm ve Xcode kurulu olduğundan emin ol.
2. `opencode.json` içinde `mcp.servers.mobilebuildmcp.disabled` değerini `false` yap.
3. `opencode mcp list` ile bağlantıyı kontrol et.
4. Araç adı ve desteklenen eylemleri bağlı MCP'nin canlı kataloğundan öğren; tool isimleri ve özellikleri sürüme göre değişebilir.
5. `mobilebuildmcp@latest` yerine doğrulanmış/sabit paket sürümünü sabitlemek üretim projelerinde tercih edilir.

## Önemli komutlar
```bash
xcodebuild -version
xcrun simctl list devices available
xcodebuild -list -project MyApp.xcodeproj
xcodebuild build -project MyApp.xcodeproj -scheme MyApp -destination 'generic/platform=iOS Simulator'
IOS_PROJECT=MyApp.xcodeproj IOS_SCHEME=MyApp IOS_SIMULATOR='iPhone 17 Pro' ./scripts/run-ios-tests.sh
```
`MyApp` ve simulator adları örnektir; gerçek projeden öğrenilmelidir.
