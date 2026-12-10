# Toqdas iOS — Traceability Matrix

**Proje:** ToqdasIOS
**Tarih:** 21.11.2026

---

## 1. Feature → Screen → API → Test

| Feature ID | Feature | Ekran (Dosya) | API (ToggAPI) | Core Modül | Test Dosyası |
|---|---|---|---|---|---|
| F-AUTH-01 | OAuth2 PKCE login | `LoginView` | `login()` | `LoginCoordinator` | — |
| F-AUTH-02 | Session store | `LoginView` | `hasSession()` | `SessionStore` | — |
| F-VEH-01 | Araç listesi | `GarageView` | `vehicles()` | `GarageModel` | — |
| F-VEH-02 | Araç seçimi | `GarageView` header | — | `GarageModel.select()` | — |
| F-VEH-05 | Araç fotoğrafı | `DashboardView`/`VehicleVisualCard` | — (yerel store) | `VehiclePhotoStore` (planlı) | `VehiclePhotoStoreTests` (planlı) |
| F-DASH-01 | Tab yapısı | `DashboardView` | — | — | `ToqdasFlowTests` |
| F-DASH-02 | Status hero | `DashboardView` | `details()` | `LastSeenSummary` | — |
| F-DASH-04 | Hızlı işlemler | `DashboardView` | — | `BLECommandPolicy` | `BLECommandPolicyTests` |
| F-BLE-01 | BLE bağlantı | `DashboardView` | — | `BleConnection` | `BleConnectionTests` |
| F-BLE-02 | Kimlik doğrulama | `DashboardView` | `getCertificate()` | `BleAuth`, `CertificateLifecycle` | — |
| F-BLE-03 | Komut gönderimi | `CommandView` | — | `BleConnection.sendCommand()` | `BleConnectionTests` |
| F-BLE-04 | Komut kapısı | `DashboardView` | — | `BLECommandPolicy` | `BLECommandPolicyTests` |
| F-BLE-05 | Yeniden bağlanma | `BleLinkCoordinator` | — | `BleReconnectPolicy` | `BleReconnectPolicyTests` |
| F-BLE-06 | Kopma yönetimi | `DashboardView` | — | `LockVerificationPolicy` | `LockVerificationPolicyTests` |
| F-BLE-07 | Tanı raporu | `CommandView` | — | `BLEDiagnosticReport` | — |
| F-BLE-08 | Key discovery | `KeyDiscoveryView` | `checkPhoneRelation()` | `KeyDiscoveryPolicy`, `KeyDiscoverySession` | `KeyDiscoveryPolicyTests` |
| F-LOCK-01 | Kilitle | `DashboardView`/`CommandView` | — | `BleConnection.lock()` | — |
| F-LOCK-02 | Kilidi aç | `DashboardView`/`CommandView` | — | `BleConnection.unlock()` | — |
| F-LOCK-03 | Kilit sonrası cam | `DashboardView` | — | `BleConnection.closeWindowsAfterLockAck()` | — |
| F-LOCK-04 | Cam aç/kapat | `DashboardView`/`CommandView` | — | `BleConnection.windowsOpen/Close()` | — |
| F-LOCK-05 | Bagaj aç/kapat | `CommandView` | — | `BleConnection.trunkOpen/Close()` | — |
| F-LOCK-06 | Kilit doğrulama | `DashboardView` | — | `LockVerificationPolicy` | `LockVerificationPolicyTests` |
| F-PROX-01 | Yakınlık algılama | `DashboardView` | — | `ProximityGate` | `ProximityAutomationTests` |
| F-PROX-02 | Otomatik açma | `DashboardView` | — | `ProximityCycleGuard` | `ProximityCycleGuardTests` |
| F-PROX-03 | Otomatik kilitleme | `DashboardView` | — | `ProximityCycleGuard` | `ProximityCycleGuardTests` |
| F-PROX-04 | Uzaklaşınca bilet | `DashboardView` | — | `DeferredLockTicket` | `DeferredLockTicketTests` |
| F-PROX-05 | Kalibrasyon | `ProximityCalibrationSheet` | — | `ProximityCalibration` | `ProximityAutomationTests` |
| F-PROX-06 | Profil seçimi | `DashboardView` | — | `ProximityProfile` | `ProximityAutomationTests` |
| F-PROX-07 | Oto-kapanma sayacı | `DashboardView` | — | `ProximityAutoOffPolicy` | `ProximityAutomationTests` |
| F-PROX-08 | Geofence | `GeofenceManager` | — | `GeofencePolicy` | `GeofencePolicyTests` |
| F-PROX-09 | 30 sn yeniden açma | `DashboardView` | — | `AutoUnlockReverifyPolicy` | `ProximityAutomationTests` |
| F-PROX-10 | 90 sn grace | `DashboardView` | — | `AutoUnlockReverifyPolicy` | `ProximityAutomationTests` |
| F-CLIM-01 | Klima durumu | `ClimateCard` | gRPC `GetClimateControlStatus` | `ClimateSettings` | — |
| F-CLIM-02 | Klima komutu | `ClimateCard` | gRPC `SendClimateControlCommand` | — | — |
| F-CHG-01 | Canlı şarj | `DashboardView` (energy tab) | `details()` | `ChargingSessionTracker` | — |
| F-CHG-02 | Şarj geçmişi | `DashboardView` | — | `ChargingSessionStore` | — |
| F-CHG-03 | Şarj hedefi | `DashboardView` | — | `ChargingTargetStore` | — |
| F-CHG-04 | Şarj bütçesi | `ChargingBudgetCard` | — | `ChargingBudget` | — |
| F-CHG-05 | EPDK istasyonları | `ChargingStationsView` | EPDK API | `EPDKStationService`, `EPDKCatalog` | — |
| F-DRV-01 | Sürüş istatistikleri | `DriveExperienceView` | `DriveExperience` API | `DrivingStats` | — |
| F-DRV-02 | Sürüş yetkilendirme | `QuickStartView` | — | `QuickStartPolicy` | `QuickStartPolicyTests` |
| F-DRV-03 | Journey detay | `DriveExperienceView` | `DriveExperience` API | — | — |
| F-VOICE-01 | Ses tanıma | `VoiceSheet` | — | `VoiceSession` | — |
| F-VOICE-02 | Komut ayrıştırma | `VoiceSheet` | — | `VoiceCommandParser`, `VoiceIntent` | `VoiceCommandParserTests` |
| F-VOICE-03 | Sesli komut politikası | `VoiceSheet` | — | `VoiceCommandPolicy` | `VoiceCommandPolicyTests` |
| F-VOICE-04 | VoiceSheet UI | `VoiceSheet` | — | — | — |
| F-KEY-01 | Telefon anahtarı | `BleAuth` | — | `PhoneKeyStore` | — |
| F-KEY-02 | Sertifika akışı | `BleAuth` | `getCertificate()`, `claimCar()` | `CertificateLifecycle` | — |
| F-KEY-03 | Paylaşılan anahtar | `CommandView` | `acceptSharedKeyInvitation()` | `KeySharing` | — |
| F-KEY-04 | Anahtar keşfi | `KeyDiscoveryView` | `checkPhoneRelation()` | `KeyDiscoveryPolicy`, `KeyDiscoverySession` | `KeyDiscoveryPolicyTests` |
| F-KEY-05 | Anahtar paylaşımı | `CommandView` | `readSharedCertificate()` | — | — |
| F-MAINT-01 | Bakım hatırlatıcıları | `MaintenanceCard` | — | `MaintenanceReminder` | — |
| F-MAINT-02 | Servis kartları | `ServiceView` | `serviceCards()` | — | — |
| F-MAINT-03 | Bildirim merkezi | `AccountCenterView` | `notifications()`, `supportTickets()` | `NoticeThrottle` | — |
| F-WGT-01 | iOS Widget | `Widget/ToqdasWidget` | — | `VehicleWidgetSnapshot` | — |
| F-WGT-02 | Watch app | `Watch/ToqdasWatchApp` | — | `WatchSnapshot`, `WatchLink` | — |
| F-WGT-03 | Watch throttle | `Watch/ToqdasWatchApp` | — | `WatchSnapshotThrottle` | — |
| F-SET-01 | Tema | `DashboardView` | — | `DashboardTheme` | — |
| F-SET-02 | Dashboard layout | `DashboardView` | — | `DashboardCustomization` | — |
| F-SET-03 | Proximity profili | `DashboardView` | — | `ProximitySettings` | `ProximitySettingsTests` |
| F-SET-04 | Yakınlık kalibrasyonu | `ProximityCalibrationSheet` | — | `ProximityCalibration` | `ProximityAutomationTests` |
| F-DIAG-01 | BLE tanı raporu | `CommandView` | — | `BLEDiagnosticReport` | — |
| F-DIAG-02 | Hata banner'ı | `ErrorBanner` | — | `UserFacingError` | — |
| F-DIAG-03 | E2E harness | `E2EHarness` | — | — | — |

---

## 2. Test → Feature izlenebilirliği

| Test Dosyası | Kapsadığı Feature'lar | Test Sayısı |
|---|---|---|
| `ProximityAutomationTests` | F-PROX-01..10 | 11 |
| `ProximityCycleGuardTests` | F-PROX-02, F-PROX-03 | — |
| `ProximitySettingsTests` | F-SET-03, F-SET-04 | 7 |
| `BLECommandPolicyTests` | F-BLE-04, F-DASH-04 | — |
| `BleReconnectPolicyTests` | F-BLE-05 | — |
| `LockVerificationPolicyTests` | F-BLE-06, F-LOCK-06 | — |
| `VoiceCommandParserTests` | F-VOICE-02 | — |
| `VoiceCommandPolicyTests` | F-VOICE-03 | — |
| `QuickStartPolicyTests` | F-DRV-02 | — |
| `KeyDiscoveryPolicyTests` | F-KEY-04 | — |
| `DeferredLockTicketTests` | F-PROX-04 | — |
| `GeofencePolicyTests` | F-PROX-08 | — |
| `AuxiliaryBatteryPolicyTests` | F-DASH-02 | — |
| `VehicleCommandStatusTests` | F-DASH-05 | 10 |
| `ToqdasAccessibilityAuditTests` | F-DASH-01 | 1 |
| `ToqdasFlowTests` | F-DASH-01 | — |
| `ToqdasCommandTests` | F-LOCK-01..05 | — |
| `ToqdasSmokeTests` | Genel | — |

**Not:** App katmanı (DashboardView, CommandView) birim test hedefi yok. Core modülü 654 test ile kapsanıyor.

---

## 3. API → Feature izlenebilirliği

| API Endpoint | Feature ID | Dosya |
|---|---|---|
| `POST /auth/realms/.../token` | F-AUTH-01 | `ToggAPI.login()` |
| `GET /vin-manage/.../retrieveOwnerAndFriendVins` | F-VEH-01 | `ToggAPI.vehicles()` |
| `GET /info/api/v2/VehicleInfo` | F-DASH-02, F-CHG-01 | `ToggAPI.details()` |
| `GET /info/api/v1/DriveExperience/...` | F-DRV-01, F-DRV-03 | `ToggAPI.driveExperience()` |
| `GET /vin-manage/.../ServiceCards/{vin}` | F-MAINT-02 | `ToggAPI.serviceCards()` |
| `POST /smart-access/.../CheckUserPhoneRelation` | F-KEY-02 | `ToggAPI.checkPhoneRelation()` |
| `GET /smart-access/.../Certificates/GetCertificate` | F-KEY-02 | `ToggAPI.getCertificate()` |
| `POST /smart-access/.../Certificates/CreateCertificate` | F-KEY-02 | `ToggAPI.createCertificate()` |
| `POST /smart-access/.../ClaimCarToUser` | F-KEY-02 | `ToggAPI.claimCar()` |
| `POST /smart-access/.../ShareProcess/ReplyToSession` | F-KEY-03 | `ToggAPI.acceptSharedKeyInvitation()` |
| gRPC `GetClimateControlStatus` | F-CLIM-01 | `ToggAPI.climateStatus()` |
| gRPC `SendClimateControlCommand` | F-CLIM-02 | `ToggAPI.setClimate()` |
| `GET /integration/.../Notifications/all` | F-MAINT-03 | `ToggAPI.notifications()` |
| `GET /integration/.../Tickets/Tur` | F-MAINT-03 | `ToggAPI.supportTickets()` |
| `GET /integration/.../Package/Tur/subscriptions` | F-MAINT-03 | `ToggAPI.subscriptions()` |
| EPDK `sarjIstasyonlari` | F-CHG-05 | `EPDKStationService` |

---

## 4. Ekran → Feature izlenebilirliği

| Ekran (Dosya) | Feature ID'ler | Navigasyon |
|---|---|---|
| `LoginView` | F-AUTH-01..04 | Root (signed-out) |
| `GarageView` | F-VEH-01, F-VEH-02, F-VEH-04 | Root (signed-in) |
| `DashboardView` | F-DASH-01..05, F-VEH-05, F-LOCK-01..04, F-PROX-01..10, F-CLIM-01..03, F-CHG-01..04, F-SET-01..04 | Root (vehicle seçili) |
| `CommandView` | F-LOCK-05, F-BLE-03, F-BLE-07, F-KEY-03, F-KEY-05, F-DIAG-01 | Sheet |
| `QuickStartView` | F-DRV-02 | Sheet |
| `VoiceSheet` | F-VOICE-01..04 | Sheet |
| `KeyDiscoveryView` | F-BLE-08, F-KEY-04 | Sheet |
| `ProximityCalibrationSheet` | F-PROX-05, F-SET-04 | Sheet |
| `ChargingStationsView` | F-CHG-05 | Push |
| `DriveExperienceView` | F-DRV-01, F-DRV-03 | Push |
| `ServiceView` | F-MAINT-02 | Push |
| `AccountCenterView` | F-MAINT-03 | Push |
| `MaintenanceCard` | F-MAINT-01 | Dashboard (care tab) |
| `ChargingBudgetCard` | F-CHG-04 | Dashboard (energy tab) |
| `ClimateCard` | F-CLIM-01..03 | Dashboard (vehicle tab) |
| `Widget/ToqdasWidget` | F-WGT-01 | Home screen |
| `Watch/ToqdasWatchApp` | F-WGT-02, F-WGT-03, F-WUI-01..06 | Watch |

---

## 4.1 Watch UI görsel yenileme (EPIC-WUI-01)

| Requirement | Feature | Ekran/Bileşen | Test Seviyesi | Durum | Kanıt/Not |
|---|---|---|---|---|---|
| US-WUI-01 / AC-WUI-01..02 | F-WUI-01 Hero durum görünümü | `WatchGarageView` | UI/Manual | Implemented | Hero kart + durum pulu + tazelik bandı; watch build yeşil |
| US-WUI-02 / AC-WUI-03..04 | F-WUI-02 Komut aksiyonları | `WatchGarageView` | UI/Manual | Implemented | Büyük Kilitle/Aç/Bagaj düğmeleri; onay+ready+taze kuralı korundu |
| US-WUI-03 / AC-WUI-05 | F-WUI-03 Metrik grid | `WatchGarageView` | UI | Implemented | 2 sütun metrik kartları; eksik değer `—` |
| US-WUI-04 / AC-WUI-06 | F-WUI-04 Durum bandı/state'ler | `WatchGarageView` + `WatchLink` | UI/Unit | Implemented | Durum bandı + stale/unreachable/recovering metinleri korundu |
| US-WUI-05 / AC-WUI-07 | F-WUI-05 Erişilebilirlik | `WatchGarageView` | Manual A11y | Partial | Erişilebilirlik etiketleri eklendi; VoiceOver/Dynamic Type manuel doğrulama bekliyor |
| US-WUI-06 / AC-WUI-08 | F-WUI-06 Araç görsel temsili | `WatchGarageView` + snapshot kararı | Design Review | Open | [KARAR-AÇIK-WUI-01] |

## 4.2 Ürün keşfi ve iyileştirme (EPIC-DIS-01)

| Requirement | Feature | Ekran/Bileşen | Test Seviyesi | Durum | Kanıt/Not |
|---|---|---|---|---|---|
| US-DIS-01 / AC-DIS-01..02 | FD-WCH-01 Watch kurulum durumu | DashboardView | Unit + UI | Planned | `toqdas.watch.sync.v1` okuma |
| US-DIS-02 / AC-DIS-03..04 | FD-SIRI-01 Son komut intent | ReadOnlyIntents | Unit | Planned | VehicleCommandStatusStore |
| US-DIS-03 / AC-DIS-05 | FD-LA-01 Live Activity | Widget bundle | Manual/UI | POC | [POC-GEREKLİ] ActivityKit |
| US-DIS-04 / AC-DIS-06 | FD-DIAG-01 Tanı özeti | CommandView/Ayarlar | Unit + UI | Planned | BLEDiagnosticReport |
| IMP-PRX-01 | Yakınlık döngüsü guard kalıcılığı | ProximityViewModel | Unit | Planned | ProximityCycleGuard |
| IMP-PRX-02 | Geçersiz kalibrasyon gerekçesi | DashboardView+Bluetooth | UI | Planned | ProximityCalibration |
| IMP-PRX-03 | ProximityCycleGuard kalıcılığı | ProximityCycleGuard | Unit | Planned | StorageKeys |

## 4.4 Geliştirme izlenebilirliği (Implementation)

| Feature ID | HEAL-ID | Kaynak Dosya | Build | Test | Durum |
|---|---|---|---|---|---|
| IMP-PRX-02 | — | App/DashboardView+Bluetooth.swift | ✅ | UI (manuel) | READY_FOR_QA |
| IMP-PRX-01 | — | Core/ProximityCycleGuard.swift, App/ProximityViewModel.swift | ✅ | Unit | READY_FOR_QA |
| IMP-PRX-03 | — | Core/ProximityCycleGuardStore.swift, App/ProximityViewModel.swift | ✅ | 4/4 passed | READY_FOR_QA |
| FD-WCH-01 | — | App/DashboardView+Body.swift | ✅ | UI (manuel) | READY_FOR_QA |
| FD-DIAG-01 | — | App/DashboardView+Body.swift | ✅ | UI (manuel) | READY_FOR_QA |
| FD-SIRI-01 | — | App/ReadOnlyIntents.swift, App/CarShortcuts.swift | ✅ | Unit (manuel) | READY_FOR_QA |

## 4.3 Ürün keşfi ve iyileştirme (EPIC-DIS-01)

| Requirement | Feature | Ekran/Bileşen | Test Seviyesi | Durum | Kanıt/Not |
|---|---|---|---|---|---|
| US-DIS-01 / AC-DIS-01..02 | FD-WCH-01 Saat kurulum durumu | DashboardView | Unit + UI | Planned | `toqdas.watch.sync.v1` okuma |
| US-DIS-02 / AC-DIS-03..04 | FD-SIRI-01 Son komut intent | ReadOnlyIntents | Unit | Planned | VehicleCommandStatusStore |
| US-DIS-03 / AC-DIS-05 | FD-LA-01 Live Activity | Widget bundle | Manual/UI | POC | [POC-GEREKLİ] ActivityKit |
| US-DIS-04 / AC-DIS-06 | FD-DIAG-01 Tanı özeti | CommandView/Ayarlar | Unit + UI | Planned | BLEDiagnosticReport |
| IMP-PRX-01 | Yakınlık döngüsü guard kalıcılığı | ProximityViewModel | Unit | Planned | ProximityCycleGuard |
| IMP-PRX-02 | Geçersiz kalibrasyon gerekçesi | DashboardView+Bluetooth | UI | Planned | ProximityCalibration |
| IMP-PRX-03 | ProximityCycleGuard kalıcılığı | ProximityCycleGuard | Unit | Planned | StorageKeys |

## 5. Eksikler / açık maddeler

| Madde | Açıklama | Öncelik |
|---|---|---|
| F-VEH-05 Araç fotoğrafı | VIN başına yerel fotoğraf seç/göster/kaldır; PhotosPicker + VehiclePhotoStore + testler planlandı | Orta |
| EPIC-WUI-01 Watch UI görsel yenileme | Hero/metrik/aksiyon hiyerarşisi planlandı; implementasyon bekliyor | Orta |
| KARAR-AÇIK-WUI-01 | Araç fotoğrafı watch’a aktarılacak mı? İlk dilimde öneri: hayır, yer tutucu | Orta |
| KARAR-AÇIK-WUI-02 | Watch metinleri Localizable altyapısına taşınacak mı? | Düşük |
| KARAR-AÇIK-WUI-03 | Watch UI snapshot/XCUITest screenshot hedefi eklenecek mi? | Düşük |
| App birim test hedefi | DashboardView/CommandView için Xcode GUI test target'ı yok | Orta |
| Android F0 saha doğrulaması | Bağlı Android telefon gerekli | Yüksek |
| iOS proximity saha doğrulaması | Yeni eşikler/debounce ile araç başında test | Yüksek |
| Cam konumu doğrulaması | Telemetride pencere durumu yok; fiziksel doğrulama gerekli | Orta |
| Eşik kalibrasyonu güncelleme | Önerilen yakın −42, uzak −87 (45 dB) ile yeniden kalibrasyon | Orta |
EOF
echo "written"