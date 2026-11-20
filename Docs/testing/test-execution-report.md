# Toqdas iOS — Test Execution Report

**Proje:** ToqdasIOS
**Tarih:** 21.11.2026
**Ortam:** macOS, Xcode 15+, Swift 5.9

---

## 1. Birim test sonuçları (Core SPM)

| Metrik | Değer |
|---|---|
| Toplam test | 654 |
| Geçen | 654 |
| Başarısız | 0 |
| Süre | ~0.9 sn |
| Komut | `swift test --no-parallel` |
| Son koşu | 21.11.2026, 10 ardışık koşu, 0 hata |

---

## 2. UI test sonuçları (XCUITest)

| Metrik | Değer |
|---|---|
| Toplam test | 14 |
| Geçen | 14 (son koşu) |
| Başarısız | 0 |
| Süre | ~140 sn (simülatör) |
| Komut | `xcodebuild test -scheme Toqdas -only-testing:ToqdasUITests` |

---

## 3. Build sonuçları

| Hedef | Durum | Süre |
|---|---|---|
| Toqdas (Debug, Simulator) | ✅ SUCCEEDED | ~2 dk |
| Toqdas (Release, Device) | ✅ SUCCEEDED (archive) | ~5 dk |
| ToqdasWatch | ✅ SUCCEEDED | — |
| ToqdasWidget | ✅ SUCCEEDED | — |

---

## 4. Cihaz kurulum sonuçları

| Cihaz | Durum | Sürüm |
|---|---|---|
| iPhone 17 Pro Max | ✅ Kurulu | 1.0.0 (2) |
| Apple Watch Ultra 2 | ✅ Kurulu | 1.0.0 (2) |

---

## 5. Test edilemeyen alanlar

| Alan | Neden | Öneri |
|---|---|---|
| BLE handshake (GATT) | Mock peripheral yok | Mock CBPeripheral ile simülasyon |
| ToggAPI endpoint'leri | Gerçek ağ gerekli | URLProtocol mock |
| Proximity saha testi | RSSI fiziksel | Manuel saha testi |
| Widget snapshot | Xcode test target'ı yok | Widget test target'ı ekle |
| App birim testleri | Xcode GUI target'ı yok | App test target'ı ekle |

---

## 6. Flaky test durumu

- `VehicleCommandStatusTests.testSaveNotifiesSurfacesOncePerActualChange` — **düzeltildi** (root cause: JSONEncoder non-deterministic key ordering).
- 10 ardışık koşu, 0 hata.
- Diğer flaky test adayı yok.
EOF
echo "written"