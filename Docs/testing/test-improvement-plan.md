# Toqdas iOS — Test Improvement Plan

**Proje:** ToqdasIOS
**Tarih:** 21.11.2026

---

## 1. Kısa vadeli (1–2 hafta)

| # | Görev | Etki | Maliyet | Öncelik |
|---|---|---|---|---|
| 1 | App birim test target'ı ekle (Xcode) | Yüksek | 1 gün | P1 |
| 2 | ToggAPI mock HTTP testleri (20+ test) | Yüksek | 2 gün | P1 |
| 3 | BLE mock peripheral testleri (15+ test) | Orta | 3 gün | P2 |
| 4 | Smoke test planı (Xcode Test Plan) oluştur | Orta | 0.5 gün | P2 |
| 5 | CI/CD pipeline (GitHub Actions) | Orta | 1 gün | P2 |

## 2. Orta vadeli (1 ay)

| # | Görev | Etki | Maliyet | Öncelik |
|---|---|---|---|---|
| 6 | Proximity saha testi otomasyonu (mock RSSI) | Orta | 2 gün | P2 |
| 7 | Widget snapshot testi | Düşük | 1 gün | P3 |
| 8 | XCUITest kritik akışlar (komut, proximity) | Orta | 2 gün | P2 |
| 9 | Test coverage raporu (xccov) | Düşük | 0.5 gün | P3 |
| 10 | Flaky test izleme (CI'da 3 koşu) | Orta | 0.5 gün | P2 |

## 3. Uzun vadeli (3+ ay)

| # | Görev | Etki | Maliyet | Öncelik |
|---|---|---|---|---|
| 11 | Swift Testing'e geçiş (Xcode 16+) | Orta | 3 gün | P3 |
| 12 | Property-based testing (SwiftCheck) | Düşük | 2 gün | P3 |
| 13 | Performance regression testleri (Instruments) | Düşük | 3 gün | P3 |
| 14 | Android paritesi testleri (Espresso) | Yüksek | 5 gün | P2 |

---

## 4. Hızlı kazanımlar (hemen yapılabilir)

1. **App test target'ı:** Xcode → File → New → Target → Unit Testing Bundle. 30+ ViewModel/UseCase testi ekle.
2. **MockAPIClient:** Zaten `DIContainer.swift`'te mevcut. ToggAPI testlerinde kullan.
3. **MockBLEService:** Zaten `DIContainer.swift`'te mevcut. BLE testlerinde kullan.
4. **Test izolasyonu:** `UserDefaults(suiteName: UUID)` + `NotificationCenter()` pattern'ı mevcut.

---

## 5. Test yazma öncelikleri

| Öncelik | Alan | Gerekçe |
|---|---|---|
| P1 | App birim testleri (ViewModel, UseCase) | 0 test, regresyon riski yüksek |
| P1 | API entegrasyon testleri (mock HTTP) | Ağ hataları yakalanamıyor |
| P2 | BLE handshake simülasyonu | Donanım bağımlılığı |
| P2 | Proximity saha testi otomasyonu | Manuel, tekrarlanamaz |
| P3 | Widget/Watch snapshot | Düşük risk |

---

## 6. Başarı kriterleri

- [ ] App birim test target'ı mevcut (30+ test)
- [ ] API mock testleri (20+ test)
- [ ] CI/CD pipeline (GitHub Actions) yeşil
- [ ] Flaky test sayısı: 0
- [ ] Test coverage: Core %90+, App %60+
- [ ] Smoke test süresi < 5 dk
EOF
echo "written"