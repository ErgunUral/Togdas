# Toqdas iOS — Test Inventory

**Proje:** ToqdasIOS
**Tarih:** 21.11.2026

---

## 1. Test dosyaları (Core SPM — 83 dosya, 654 test)

### Policy / Decision (15 dosya)
| Dosya | Test Sayısı | Kapsam |
|---|---|---|
| `ProximityAutomationTests` | 11 | ProximityGate, ProximityCalibration, AutoUnlockReverifyPolicy |
| `ProximityCycleGuardTests` | — | ProximityCycleGuard (tek bilet, 30 sn guard) |
| `ProximitySettingsTests` | 7 | Profil/kalibrasyon/oto-kapanma kalıcılığı |
| `BLECommandPolicyTests` | — | Komut kapısı (READY + taze telemetri) |
| `BleReconnectPolicyTests` | — | Yeniden bağlanma, backoff, zayıf sinyal |
| `LockVerificationPolicyTests` | — | 30 sn doğrulama penceresi |
| `VoiceCommandPolicyTests` | — | Sesli komut kuralları |
| `VoiceCommandParserTests` | — | Komut ayrıştırma |
| `QuickStartPolicyTests` | — | Sürüş yetkilendirme |
| `KeyDiscoveryPolicyTests` | — | Anahtar keşfi (K00–K07) |
| `GeofencePolicyTests` | — | Geofence kuralları |
| `AuxiliaryBatteryPolicyTests` | — | 12 V akü politikası |
| `TirePressurePolicyTests` | — | Lastik basıncı |
| `DeferredLockTicketTests` | — | Uzaklaşınca kilitleme bileti |
| `ProximityPowerGateTests` | 4 | Güç durumu kontrolü |

### Store / Persistence (8 dosya)
| Dosya | Test Sayısı | Kapsam |
|---|---|---|
| `VehicleCommandStatusTests` | 10 | Komut durumu bildirim mantığı |
| `ChargingSessionStoreTests` | — | Şarj oturumu kalıcılığı |
| `ChargingTargetStoreTests` | — | Şarj hedefi kalıcılığı |
| `BLECommandHistoryStoreTests` | — | Komut geçmişi |
| `AuxiliaryBatteryHistoryStoreTests` | — | 12 V geçmişi |
| `ProximitySettingsTests` | 7 | Yakınlık ayarları |
| `DeferredLockSettingsTests` | — | Bilet kalıcılığı |
| `CloudSnapshotStoreTests` | — | Cloud snapshot cache |

### Model / Format (12 dosya)
| Dosya | Test Sayısı | Kapsam |
|---|---|---|
| `ProximityAutomationTests` | 11 | ProximityGate, Calibration, AutoUnlockReverifyPolicy |
| `ProximityCalibrationAgeTests` | — | Kalibrasyon yaş kontrolü |
| `TurkishFormatTests` | — | Türkçe biçimlendirme |
| `ExperienceFormatTests` | — | Deneyim formatı |
| `VisualToneTests` | — | Görsel ton |
| `VehicleStateSnapshotTests` | — | Araç durum snapshot |
| `WatchSnapshotTests` | — | Watch snapshot |
| `WatchSnapshotThrottleTests` | — | Throttle (30 sn) |
| `ChargingBudgetTests` | — | Şarj bütçesi |
| `ChargingEstimateTests` | — | Şarj tahmini |
| `DrivingStatsTests` | — | Sürüş istatistikleri |
| `MaintenanceReminderTests` | — | Bakım hatırlatıcıları |

### BLE / Transport (10 dosya)
| Dosya | Test Sayısı | Kapsam |
|---|---|---|
| `BleConnectionTests` | — | BLE bağlantı, komut, handshake |
| `BleReconnectPolicyTests` | — | Yeniden bağlanma politikası |
| `BleTimeoutPolicyTests` | — | Timeout politikası |
| `BleStatusWatchdogTests` | — | Bağlantı izleme |
| `BlePhaseTests` | — | Faz yönetimi |
| `BlePhaseLogTests` | — | Faz logu |
| `BleRestorePlanTests` | — | Geri yükleme planı |
| `BleSessionQualityTests` | — | Oturum kalitesi |
| `BleFailureTests` | — | Hata tipleri |
| `BleIssueTests` | — | Sorun tipleri |

### Diğer Core (38 dosya)
| Kategori | Dosyalar | Kapsam |
|---|---|---|
| Klima | `ClimateStatusTests` | Klima durumu |
| Anahtar | `KeyDiscoveryPolicyTests`, `KeyIdentityTests`, `KeySharingTests` | Anahtar keşfi/paylaşımı |
| Sertifika | `CertificateLifecycleTests`, `CertificateProvenanceTests`, `ClaimResponseShapeTests` | Sertifika akışı |
| Ses | `VoiceCommandParserTests`, `VoiceCommandPolicyTests`, `VoiceIntentTests` | Sesli komut |
| Bildirim | `NotificationDedupeTests`, `NotificationPosterTests`, `NoticeThrottleTests` | Bildirim tekilleştirme |
| Geofence | `GeofencePolicyTests` | Geofence |
| Ağ | `NetworkRetryPolicyTests`, `ReconnectBudgetTests` | Ağ dayanıklılığı |
| Widget | `WidgetRefreshPolicyTests` | Widget yenileme |
| Form/Format | `TurkishFormatTests`, `ExperienceFormatTests`, `VisualToneTests` | Biçimlendirme |
| Diğer | `ScenarioContentTests`, `AuxiliaryBatteryHistoryTests`, `ChargingBudgetTests`, `EPDKCatalogTests`, `EnergyPricingTests`, `TirePressurePolicyTests`, `MaintenanceReminderTests`, `DeferredLockTicketTests`, `DeferredLockSettingsTests`, `AutomaticCommandLedgerTests`, `ProximityAutoCalibrationSuggesterTests`, `ProximityLatencyMeterTests`, `LockAckNarrationTests`, `ShortcutLinkTests`, `VoiceChatTests`, `VoiceSessionTests`, `WatchDiagnosticsTests`, `WatchSoundPolicyTests`, `ChargingSessionTrackerTests`, `ChargingEstimateTests`, `DrivingStatsTests`, `ProtocolModelsTests`, `GRPCProtoTests`, `UserFacingErrorTests`, `KeyValueStoreTests`, `CloudSnapshotStoreTests`, `AuxiliaryBatteryHistoryTests` | Çeşitli |

---

## 2. UI test dosyaları (UITests — 11 dosya, 14 test)

| Dosya | Kapsam |
|---|---|
| `ToqdasSmokeTests` | Uygulama açılış, temel ekranlar |
| `ToqdasFlowTests` | Kullanıcı akışları |
| `ToqdasCommandTests` | BLE komut akışları |
| `ToqdasNavigationTests` | Ekran geçişleri |
| `ToqdasAccessibilityTests` | Erişilebilirlik |
| `ToqdasAccessibilityAuditTests` | Erişilebilirlik denetimi |
| `ToqdasLayoutTests` | Layout kontrolleri |
| `ToqdasSettingsTests` | Ayarlar |
| `ToqdasStoreSeedTests` | Store seed (test veri) |
| `ToqdasGuideTests` | Rehber ekranları |
| `ToqdasUITestSupport` | Test yardımcıları |

---

## 3. Eksik test alanları

| Alan | Durum | Öncelik |
|---|---|---|
| App birim test target'ı | Yok (Xcode GUI) | Yüksek |
| ToggAPI entegrasyon testi | Yok | Yüksek |
| BLE handshake simülasyonu | Yok | Orta |
| Proximity saha testi | Manuel | Yüksek |
| Widget snapshot testi | Yok | Düşük |
| Watch UI testi | Yok | Düşük |
| EPDK istasyon testi | Yok | Düşük |

---

## 4. Test dağılımı

| Seviye | Dosya Sayısı | Test Sayısı | Oran |
|---|---|---|---|
| Unit (Core) | 83 | 654 | ~98% |
| UI (XCUITest) | 11 | 14 | ~2% |
| Integration | 0 | 0 | 0% |
| **Toplam** | **94** | **668** | **100%** |

---

## 5. Kritik test boşlukları

1. **App katmanı test edilemez** — DashboardView, CommandView, ToggAPI için birim test target'ı yok.
2. **API mock testi yok** — ToggAPI endpoint'leri gerçek ağ olmadan test edilemiyor.
3. **BLE handshake simülasyonu yok** — BleConnection GATT akışı mock peripheral ile test edilemiyor.
4. **Proximity saha testi manuel** — RSSI eşikleri, debounce, grace davranışları otomatik test edilemiyor.
5. **Widget snapshot testi yok** — Widget içeriği snapshot ile doğrulanmıyor.
EOF
echo "written"