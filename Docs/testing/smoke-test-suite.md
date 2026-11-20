# Toqdas iOS — Smoke Test Suite

**Proje:** ToqdasIOS
**Tarih:** 21.11.2026

---

## 1. Smoke test kapsamı

Uygulamanın temel işlevlerinin çalıştığını doğrular. Her build/deploy sonrası çalıştırılır.

## 2. Smoke test listesi (XCUITest)

| Test ID | Test Adı | Açıklama | Öncelik | Dosya |
|---|---|---|---|---|
| SM-001 | `testAppLaunches` | Uygulama açılıyor, crash yok | P1 | `ToqdasSmokeTests` |
| SM-002 | `testLoginScreenVisible` | Giriş ekranı görünür | P1 | `ToqdasSmokeTests` |
| SM-003 | `testDashboardLoads` | Dashboard tab'ları görünür (test fixture ile) | P1 | `ToqdasSmokeTests` |
| SM-004 | `testQuickActionsVisible` | Hızlı işlem butonları görünür | P1 | `ToqdasSmokeTests` |
| SM-005 | `testNavigationTabs` | 4 tab geçişi çalışır | P2 | `ToqdasFlowTests` |
| SM-006 | `testSettingsAccessible` | Ayarlar ekranı açılır | P2 | `ToqdasSettingsTests` |
| SM-007 | `testAccessibilityAudit` | Erişilebilirlik denetimi 0 ihlal | P2 | `ToqdasAccessibilityAuditTests` |

## 3. Smoke test çalıştırma

```bash
xcodebuild test -project Toqdas.xcodeproj -scheme Toqdas \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -derivedDataPath build \
  -only-testing:ToqdasUITests/ToqdasSmokeTests \
  -only-testing:ToqdasUITests/ToqdasFlowTests
```

## 4. Başarı kriterleri

- Tüm smoke testler yeşil.
- Uygulama 3 sn içinde açılıyor.
- Crash yok.
- Temel ekranlar render ediliyor.

## 5. Smoke test planı (Xcode Test Plan)

Dosya: `ToqdasSmoke.xctestplan` (oluşturulacak)

```json
{
  "testTargets": [
    { "target": { "name": "ToqdasUITests" }, "selectedTests": ["ToqdasSmokeTests", "ToqdasFlowTests"] }
  ]
}
```
EOF
echo "written"