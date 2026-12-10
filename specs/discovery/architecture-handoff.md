# Mimari devir dokümanı

**Tarih:** 25.11.2026

## Yüksek öncelikli özellikler için teknik devir

### FD-WCH-01 — Saat kurulum durumu

- **Feature ID:** FD-WCH-01
- **Feature Description:** iPhone'da saat kurulum ve eşitleme durumunu göster
- **Business Value:** Orta
- **Technical Requirements:** `toqdas.watch.sync.v1` UserDefaults okuma
- **Existing Dependencies:** WatchLink, UserDefaults
- **Required Capabilities:** Yok (yerel)
- **Security Constraints:** PII yok
- **Architecture Questions:** Saat durumu hangi ekranda gösterilecek?
- **Open Decisions:** [KARAR-AÇIK-DIS-01]
- **PoC Requirements:** Yok
- **Technical Feasibility:** READY
- **Proposed Acceptance Criteria:** AC-DIS-01, AC-DIS-02

### FD-SIRI-01 — Son komut salt okunur intent

- **Feature ID:** FD-SIRI-01
- **Feature Description:** Siri'den son komut sonucunu sorgula
- **Business Value:** Düşük
- **Technical Requirements:** VehicleCommandStatusStore okuma
- **Existing Dependencies:** VehicleCommandStatusStore, ReadOnlyIntents
- **Required Capabilities:** AppIntents (mevcut)
- **Security Constraints:** Salt okunur, komut göndermez
- **Architecture Questions:** Intent hangi parametreleri alacak?
- **Open Decisions:** [KARAR-AÇIK-DIS-02]
- **PoC Requirements:** Yok
- **Technical Feasibility:** READY
- **Proposed Acceptance Criteria:** AC-DIS-03, AC-DIS-04

### FD-LA-01 — Live Activity

- **Feature ID:** FD-LA-01
- **Feature Description:** Şarj veya kilit doğrulama Live Activity ile göster
- **Business Value:** Orta
- **Technical Requirements:** ActivityKit, WidgetKit
- **Existing Dependencies:** WidgetRefreshPolicy, WatchSnapshot
- **Required Capabilities:** ActivityKit entitlement
- **Security Constraints:** PII gösterilmemeli
- **Architecture Questions:** Hangi senaryoda kullanılacak? (Şarj hedefi vs kilit doğrulama)
- **Open Decisions:** [KARAR-AÇIK-DIS-01]
- **PoC Requirements:** ActivityKit entitlement doğrulama
- **Technical Feasibility:** [POC-GEREKLİ]
- **Proposed Acceptance Criteria:** AC-DIS-05

### FD-DIAG-01 — Cihaz içi tanı özeti

- **Feature ID:** FD-DIAG-01
- **Feature Description:** BLE tanı olaylarını cihazda düz metin olarak oku
- **Business Value:** Orta
- **Technical Requirements:** BLEDiagnosticReport, WatchDiagnostics okuma
- **Existing Dependencies:** BLEDiagnosticReport, WatchDiagnostics
- **Required Capabilities:** Yok (yerel)
- **Security Constraints:** VIN/PII filtrelenmeli
- **Architecture Questions:** Tanı özeti nerede gösterilecek?
- **Open Decisions:** [KARAR-AÇIK-DIS-02]
- **PoC Requirements:** Yok
- **Technical Feasibility:** READY
- **Proposed Acceptance Criteria:** AC-DIS-06

### IMP-PRX-01 — Yakınlık döngüsü guard kalıcılığı

- **Feature ID:** IMP-PRX-01
- **Feature Description:** Oturum yenilenmesinde farSeenInCycle kaybetmesin
- **Business Value:** Yüksek
- **Technical Requirements:** ProximityCycleGuard kalıcılığı
- **Existing Dependencies:** ProximityCycleGuard, ProximityViewModel
- **Required Capabilities:** Yok (yerel)
- **Security Constraints:** Düşük
- **Architecture Questions:** Guard durumu nerede saklanacak?
- **Open Decisions:** [KARAR-AÇIK-DIS-03]
- **PoC Requirements:** Yok
- **Technical Feasibility:** READY
- **Proposed Acceptance Criteria:** Given/When/Then (feature-plan.md)

### IMP-PRX-02 — Geçersiz kalibrasyon gerekçesi görünür

- **Feature ID:** IMP-PRX-02
- **Feature Description:** Anahtar neden kilitli sürekli yazılsın
- **Business Value:** Orta
- **Technical Requirements:** ProximityCalibration.isValid kontrolü
- **Existing Dependencies:** ProximityCalibration, DashboardView+Bluetooth
- **Required Capabilities:** Yok (yerel)
- **Security Constraints:** Düşük
- **Architecture Questions:** Yok
- **Open Decisions:** Yok
- **PoC Requirements:** Yok
- **Technical Feasibility:** READY
- **Proposed Acceptance Criteria:** UI testi

### IMP-PRX-03 — ProximityCycleGuard kalıcılığı

- **Feature ID:** IMP-PRX-03
- **Feature Description:** Guard durumunu UserDefaults'a yaz
- **Business Value:** Orta
- **Technical Requirements:** StorageKeys, UserDefaults
- **Existing Dependencies:** ProximityCycleGuard, StorageKeys
- **Required Capabilities:** Yok (yerel)
- **Security Constraints:** Düşük
- **Architecture Questions:** Hangi UserDefaults anahtarı?
- **Open Decisions:** [KARAR-AÇIK-DIS-03]
- **PoC Requirements:** Yok
- **Technical Feasibility:** READY
- **Proposed Acceptance Criteria:** Birim test