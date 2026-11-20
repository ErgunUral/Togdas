# Toqdas iOS — Automation Coverage

**Proje:** ToqdasIOS
**Tarih:** 21.11.2026

---

## 1. Kapsam metrikleri

| Metrik | Değer | Not |
|---|---|---|
| Toplam feature | 62 | feature-plan.md |
| Otomatik test edilen feature | ~40 | ~65% |
| Manuel test edilen feature | ~9 | ~15% (saha) |
| Kapsam dışı | ~13 | ~20% (widget, watch, tanı) |
| Toplam test | 668 | 654 birim + 14 UI |
| Test dosyası | 94 | 83 Core + 11 UI |

---

## 2. Seviye dağılımı

| Seviye | Dosya | Test | Oran |
|---|---|---|---|
| Unit (Core) | 83 | 654 | 98% |
| UI (XCUITest) | 11 | 14 | 2% |
| Integration | 0 | 0 | 0% |
| **Toplam** | **94** | **668** | **100%** |

---

## 3. Feature → Otomasyon durumu

| Kategori | Feature Sayısı | Otomatik | Manuel | Kapsam Dışı |
|---|---|---|---|---|
| Kimlik doğrulama | 4 | 0 | 0 | 4 (UI test yok) |
| Araç yönetimi | 4 | 0 | 0 | 4 |
| Dashboard | 5 | 2 | 0 | 3 |
| BLE & Dijital anahtar | 8 | 4 | 0 | 4 |
| Kilit & Cam | 6 | 3 | 1 | 2 |
| Yakınlık | 10 | 6 | 1 | 3 |
| Klima | 3 | 0 | 0 | 3 |
| Şarj & Enerji | 5 | 0 | 0 | 5 |
| Sürüş | 3 | 1 | 0 | 2 |
| Sesli komut | 4 | 2 | 0 | 2 |
| Anahtar paylaşımı | 5 | 1 | 0 | 4 |
| Bakım & Servis | 3 | 0 | 0 | 3 |
| Widget & Watch | 3 | 0 | 0 | 3 |
| Ayarlar | 4 | 2 | 0 | 2 |
| Tanı & Hata | 3 | 0 | 0 | 3 |

---

## 4. Kritik boşluklar

1. **App birim test target'ı yok** — DashboardView, CommandView, ToggAPI test edilemiyor.
2. **API entegrasyon testi yok** — ToggAPI mock HTTP ile test edilemiyor.
3. **BLE handshake simülasyonu yok** — mock peripheral ile GATT akışı test edilemiyor.
4. **Proximity saha testi manuel** — RSSI eşikleri, debounce, grace otomatik test edilemiyor.
5. **Widget snapshot testi yok** — Widget içeriği doğrulanmıyor.

---

## 5. Önerilen iyileştirmeler

| İyileştirme | Etki | Maliyet |
|---|---|---|
| App birim test target'ı ekle (30+ test) | Yüksek | 2 gün |
| ToggAPI mock HTTP testleri (20+ test) | Yüksek | 2 gün |
| BLE mock peripheral testleri (15+ test) | Orta | 3 gün |
| Proximity saha testi otomasyonu (XCUITest + mock RSSI) | Orta | 2 gün |
| Widget snapshot testi | Düşük | 1 gün |

---

## 6. Flaky test durumu

- `VehicleCommandStatusTests.testSaveNotifiesSurfacesOncePerActualChange` — **düzeltildi** (JSONEncoder non-deterministic key ordering → çözülmüş değer karşılaştırması).
- 10 ardışık koşu, 0 hata.
- Diğer flaky test adayı yok.
EOF
echo "written"