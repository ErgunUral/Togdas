# Toqdas iOS — Test Cases

**Proje:** ToqdasIOS
**Tarih:** 21.11.2026

---

## 1. Test case formatı

| Alan | Açıklama |
|---|---|
| Test ID | TC-XXX-NNN |
| Feature / Module | Feature ID (feature-plan.md) |
| Requirement ID | Gereksinim referansı |
| Test Level | Unit / Integration / UI / E2E |
| Test Type | Positive / Negative / Boundary / Edge |
| Priority | P1 (kritik) / P2 (önemli) / P3 (düşük) |
| Preconditions | Ön koşullar |
| Test Data | Test verisi |
| Test Steps | Adımlar |
| Expected Result | Beklenen sonuç |
| Automation Status | Automated / Manual / Not Automated |

---

## 2. Birim test senaryoları (Core)

### TC-BLE-001: Komut kapısı — READY değil
- **Feature:** F-BLE-04
- **Level:** Unit
- **Type:** Negative
- **Priority:** P1
- **Preconditions:** BLE state = disconnected
- **Test Data:** code=1 (kilitle)
- **Steps:** `BLECommandPolicy.rejection(code: 1, linkReady: false, telemetry: nil)`
- **Expected:** `.linkNotReady`
- **Automation:** Automated (`BLECommandPolicyTests`)

### TC-BLE-002: Komut kapısı — telemetri yok
- **Feature:** F-BLE-04
- **Level:** Unit
- **Type:** Negative
- **Priority:** P1
- **Preconditions:** BLE READY, telemetry = nil
- **Steps:** `BLECommandPolicy.rejection(code: 1, linkReady: true, telemetry: nil)`
- **Expected:** `.telemetryMissing`
- **Automation:** Automated

### TC-BLE-003: Komut kapısı — telemetri eski (>15 sn)
- **Feature:** F-BLE-04
- **Level:** Unit
- **Type:** Boundary
- **Priority:** P1
- **Preconditions:** Telemetri 16 sn önce alındı
- **Steps:** `BLECommandPolicy.rejection(code: 1, linkReady: true, telemetry: stale)`
- **Expected:** `.telemetryStale`
- **Automation:** Automated

### TC-BLE-004: Komut kapısı — kilit durumu bilinmiyor
- **Feature:** F-BLE-04
- **Level:** Unit
- **Type:** Negative
- **Priority:** P1
- **Preconditions:** Telemetri mevcut, `isLocked == nil`
- **Steps:** `BLECommandPolicy.rejection(code: 1, linkReady: true, telemetry: telemetryWithNilLock)`
- **Expected:** `.lockStateUnknown`
- **Automation:** Automated

### TC-BLE-005: Komut kapısı — tüm koşullar sağlanıyor
- **Feature:** F-BLE-04
- **Level:** Unit
- **Type:** Positive
- **Priority:** P1
- **Preconditions:** READY, taze telemetri, isLocked = true
- **Steps:** `BLECommandPolicy.rejection(code: 1, linkReady: true, telemetry: fresh)`
- **Expected:** `nil` (reddedilmedi)
- **Automation:** Automated

### TC-PROX-001: Yakınlık — 2 örnek gerekli (balanced)
- **Feature:** F-PROX-01
- **Level:** Unit
- **Type:** Boundary
- **Priority:** P1
- **Preconditions:** Kalibrasyon geçerli (−75/−95)
- **Steps:** `gate.update(rssi: -76)` ×1 → nil; ×2 → `.approached`
- **Expected:** İlk örnek nil, ikinci `.approached`
- **Automation:** Automated (`ProximityAutomationTests`)

### TC-PROX-002: Yakınlık — uzaklaşma 4 örnek + 8 sn
- **Feature:** F-PROX-01
- **Level:** Unit
- **Type:** Boundary
- **Priority:** P1
- **Preconditions:** Gate `.near` durumunda
- **Steps:** 4 uzak örnek (−94) 2 sn arayla → 4. örnek 8 sn'de `.departed`
- **Expected:** 3 örnek nil, 4. örnek (8 sn) `.departed`
- **Automation:** Automated

### TC-PROX-003: Yakınlık — hysteresis bandı (flap engelleme)
- **Feature:** F-PROX-01
- **Level:** Unit
- **Type:** Negative
- **Priority:** P1
- **Preconditions:** Gate `.near`, eşikler −78/−92
- **Steps:** RSSI −85 (band içinde) ×2 → nil
- **Expected:** Presence `.near` kalır, geçiş yok
- **Automation:** Automated

### TC-PROX-004: Yakınlık — kalibrasyon geçersiz (ayrım < 14 dB)
- **Feature:** F-PROX-05
- **Level:** Unit
- **Type:** Negative
- **Priority:** P2
- **Preconditions:** near=−88, far=−99 (ayrım 11 dB)
- **Steps:** `ProximityCalibration.isValid`
- **Expected:** `false`, threshold'lar `nil`
- **Automation:** Automated

### TC-PROX-005: AutoUnlockReverify — 32 sn'de tekrar aç
- **Feature:** F-PROX-09
- **Level:** Unit
- **Type:** Positive
- **Priority:** P1
- **Preconditions:** Araç kilitli, telefon yakın
- **Steps:** `shouldReverify(elapsed: 32, isLocked: true, isNear: true, attempts: 0)`
- **Expected:** `true`
- **Automation:** Automated

### TC-PROX-006: AutoUnlockReverify — 90 sn grace
- **Feature:** F-PROX-10
- **Level:** Unit
- **Type:** Boundary
- **Priority:** P2
- **Preconditions:** Açmadan 5 sn sonra uzaklaşma
- **Steps:** `allowsAutoLock(elapsedSinceAutoUnlock: 5)`
- **Expected:** `false` (grace aktif)
- **Automation:** Automated

### TC-LOCK-001: Kilit doğrulama — telemetri ile doğrulandı
- **Feature:** F-LOCK-06
- **Level:** Unit
- **Type:** Positive
- **Priority:** P1
- **Preconditions:** ACK alındı, taze telemetri isLocked=true
- **Steps:** `acceptCommandAck()` → telemetri kontrolü
- **Expected:** `.verified`, "Kilitli durum doğrulandı"
- **Automation:** Automated (BleConnectionTests)

### TC-LOCK-002: Kilit doğrulama — 30 sn içinde telemetri gelmedi
- **Feature:** F-LOCK-06
- **Level:** Unit
- **Type:** Negative
- **Priority:** P1
- **Preconditions:** ACK alındı, telemetri gelmedi
- **Steps:** 30 sn bekle → `commandVerificationTask` timeout
- **Expected:** `.failed`, "doğrulanamadı"
- **Automation:** Automated

### TC-LOCK-003: Kilit zaten hedef durumda
- **Feature:** F-LOCK-06
- **Level:** Unit
- **Type:** Edge
- **Priority:** P2
- **Preconditions:** Araç zaten kilitli, kilitle komutu gönderildi
- **Steps:** ACK + taze telemetri isLocked=true, lockStateAtSend=true
- **Expected:** "Araç zaten kilitliydi; komut onaylandı"
- **Automation:** Automated

### TC-VCMD-001: Komut durumu — bildirim yayınlanır
- **Feature:** F-DASH-05
- **Level:** Unit
- **Type:** Positive
- **Priority:** P2
- **Preconditions:** Fresh UserDefaults + NotificationCenter
- **Steps:** `save(status)` → observer count kontrolü
- **Expected:** count = 1
- **Automation:** Automated (`VehicleCommandStatusTests`)

### TC-VCMD-002: Aynı içerik — bildirim yok
- **Feature:** F-DASH-05
- **Level:** Unit
- **Type:** Negative
- **Priority:** P2
- **Preconditions:** Aynı status kaydedilmiş
- **Steps:** `save(status)` ikinci kez
- **Expected:** count değişmez
- **Automation:** Automated

### TC-RECONN-001: Yeniden bağlanma — 8 deneme sonrası durur
- **Feature:** F-BLE-05
- **Level:** Unit
- **Type:** Boundary
- **Priority:** P1
- **Preconditions:** attempts = 8
- **Steps:** `BleReconnectPolicy.action(..., attempts: 8)`
- **Expected:** `.stopped("...8 deneme...")`
- **Automation:** Automated

### TC-RECONN-002: Zayıf sinyal — geri çekilme uzatılır
- **Feature:** F-BLE-05
- **Level:** Unit
- **Type:** Positive
- **Priority:** P2
- **Preconditions:** lastRSSI = −90 (< −85)
- **Steps:** `reconnectDelay(attempt: 1, lastRSSI: -90)`
- **Expected:** base × 2 (max 30 sn)
- **Automation:** Automated

---

## 3. UI test senaryoları (XCUITest)

### TC-UI-001: Uygulama açılışı
- **Feature:** F-DASH-01
- **Level:** UI
- **Type:** Smoke
- **Priority:** P1
- **Preconditions:** Uygulama kurulu, oturum açık
- **Steps:** Uygulamayı başlat
- **Expected:** Dashboard görünür
- **Automation:** Automated (`ToqdasSmokeTests`)

### TC-UI-002: Komutlar pasif (READY değil)
- **Feature:** F-BLE-04
- **Level:** UI
- **Type:** Negative
- **Priority:** P1
- **Preconditions:** BLE bağlı değil
- **Steps:** Dashboard'da "Kilitle" düğmesini kontrol et
- **Expected:** Pasif (disabled), opacity 0.55
- **Automation:** Automated

### TC-UI-003: Erişilebilirlik denetimi
- **Feature:** F-DASH-01
- **Level:** UI
- **Type:** Accessibility
- **Priority:** P2
- **Preconditions:** Uygulama açık
- **Steps:** Erişilebilirlik denetimi çalıştır
- **Expected:** 0 ihlal
- **Automation:** Automated (`ToqdasAccessibilityAuditTests`)

---

## 4. Manuel test senaryoları

### TC-MAN-001: Yakınlık kalibrasyonu (araç başında)
- **Feature:** F-PROX-05
- **Level:** Manual
- **Type:** Positive
- **Priority:** P1
- **Preconditions:** Araç yanında, BLE bağlı
- **Steps:** Yakın ölçüm al (−42 dBm civarı), uzak ölçüm al (−87 dBm civarı)
- **Expected:** Eşikler türetilir, proximity etkinleştirilebilir
- **Automation:** Manual (saha testi)

### TC-MAN-002: Otomatik açma (yaklaş)
- **Feature:** F-PROX-02
- **Level:** Manual
- **Type:** Positive
- **Priority:** P1
- **Preconditions:** Kalibrasyon yapılmış, proximity etkin
- **Steps:** Araçtan uzaklaş, sonra yaklaş
- **Expected:** 2 ardışık yakın örnek → kilit açma komutu
- **Automation:** Manual

### TC-MAN-003: 30 sn auto-relock
- **Feature:** F-LOCK-06
- **Level:** Manual
- **Type:** Edge
- **Priority:** P2
- **Preconditions:** Araç kilitli, telefon yakın
- **Steps:** Kilidi aç, 30 sn kapı açma, telemetri kontrol et
- **Expected:** Araç 30 sn sonra kendi kilitler
- **Automation:** Manual

### TC-MAN-004: Cam darbe dizisi (8 × 1.2 sn)
- **Feature:** F-LOCK-04
- **Level:** Manual
- **Type:** Positive
- **Priority:** P2
- **Preconditions:** Araç yanında, cam açık
- **Steps:** "Camları kapat" dokun
- **Expected:** Cam 8 darbede kapanır (konum doğrulanamaz)
- **Automation:** Manual

---

## 5. Test kapsamı özeti

| Kategori | Otomatik | Manuel | Toplam |
|---|---|---|---|
| Birim (Core) | 654 | 0 | 654 |
| UI (XCUITest) | 14 | 0 | 14 |
| Manuel (saha) | 0 | 4+ | 4+ |
| **Toplam** | **668** | **4+** | **672+** |
EOF
echo "written"