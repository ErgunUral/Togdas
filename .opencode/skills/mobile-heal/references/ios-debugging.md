# iOS debugging

## Araçlar

### Xcode
- Build: `xcodebuild -project <P>.xcodeproj -scheme <S> -destination 'platform=iOS Simulator,name=iPhone 16' build`
- Test: `xcodebuild test ... -only-testing:<Target>`
- Derived data: `-derivedDataPath build`

### LLDB
- Breakpoint: `breakpoint set -n <method>`
- Print: `po <variable>`
- Backtrace: `bt`
- Watchpoint: `watchpoint set variable <var>`

### Instruments
- Time Profiler: CPU overuse
- Allocations: memory leak, excessive allocation
- Network: duplicate requests, timeout
- Energy Log: battery consumption
- Core Animation: rendering performance

### Sanitizers
- Address Sanitizer: memory corruption, use-after-free
- Thread Sanitizer: data race, race condition
- Main Thread Checker: UI on background thread

### OSLog
```swift
import os
let logger = Logger(subsystem: "com.toqdas.ios", category: "BLE")
logger.debug("BLE state: \(state)")
logger.error("Command failed: \(error)")
```

Crash log konumu: `~/Library/Logs/DiagnosticReports/`

### XCResult
```bash
xcodebuild test ... -resultBundlePath TestResults.xcresult
xcrun xcresulttool get --path TestResults.xcresult --format json
```

## Yaygın iOS hata kalıpları

### Build hataları
- Missing import: `import SwiftUI`, `import Combine`
- Type mismatch: `String` vs `String?`
- Undefined symbol: protocol conformance eksik
- Target membership: dosya doğru target'ta değil

### Runtime hataları
- Force unwrap: `value!` → `guard let value else { return }`
- Index out of range: `array[i]` → `array.indices.contains(i)`
- Unexpected nil: optional chaining kullan
- Main thread: `@MainActor` ile izole et

### Memory leak
- Retain cycle: `[weak self]` kullan
- Closure capture: `self` yerine weak reference
- Combine: `store(in: &cancellables)` ile iptal

### Performans
- Gereksiz re-render: `@State` yerine `@StateObject`
- Büyük view: alt view'lere böl
- Ağ isteği: cache kullan, duplicate engelle
- Polling: aralığı optimize et

## Simulator vs cihaz

| Özellik | Simulator | Cihaz |
|---|---|---|
| BLE | Desteklenmez (CBManager) | Desteklenir |
| Push notification | Kısmen | Tam |
| Keychain | Desteklenir | Tam |
| Performance | Yaklaşık | Gerçek |
| Background | Sınırlı | Tam |

BLE testi için mutlaka fiziksel cihaz gerekir. Simulator'da BLE testi yapma.

## Device yönetimi

```bash
# Cihaz listesi
xcrun devicectl list devices

# App kurulumu
xcrun devicectl device install app --device <UDID> <app-path>

# Log çekme
xcrun devicectl device copy from -d <UDID> --source /Library/Preferences/<bundle>.plist --domain-type appDataContainer --domain-identifier <bundle> -u mobile --destination <local-path>

# Uygulama başlatma
xcrun devicectl device process launch --device <UDID> <bundle-id>
```

## Crash analizi

1. Crash log'u bul: `~/Library/Logs/DiagnosticReports/`
2. Stack trace'i oku: son çağrılan metod
3. Thread bilgisini kontrol et: main thread mi?
4. Memory address: nil pointer, use-after-free
5. Reproduce: aynı adımları tekrarla
6. Fix: guard let, optional chaining, weak self
7. Validate: Address Sanitizer ile doğrula

## Instruments ile profiling

```bash
# Time Profiler
xctrace record --template "Time Profiler" --launch -- <app>

# Allocations
xctrace record --template "Allocations" --launch -- <app>

# Network
xctrace record --template "Network" --launch -- <app>
```

Sonuçları `.trace` dosyası olarak kaydet. Analiz için Xcode'da aç.