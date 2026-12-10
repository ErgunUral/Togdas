# Toqdas iOS — Screen Map

**Proje:** ToqdasIOS
**Tarih:** 21.11.2026

---

## 1. Navigasyon yapısı

```
ToqdasApp (@main)
└── GarageView (NavigationStack)
    ├── !signedIn → LoginView
    ├── selectedVehicle → DashboardView (tabs)
    └── no vehicle → emptyGarage
```

### DashboardView sekmeleri (DashboardTab)
| Sekme | İçerik |
|---|---|
| `vehicle` | Araç durumu, kilit, cam, bagaj, klima, sürüş, servis |
| `energy` | Şarj gözlemi, bütçe, EPDK istasyonları |
| `care` | Bakım hatırlatıcıları, tanı, servis kartları |
| `account` | Bildirimler, ticket'lar, abonelikler, ayarlar |

### Sheet'ler (DashboardView'dan)
| Sheet | Tetikleyici | Dosya |
|---|---|---|
| VoiceSheet | Sesli komut butonu | `VoiceSheet.swift` |
| BLESetupGuideSheet | BLE kurulum rehberi | `Dashboard/BLESetupGuideSheet.swift` |
| KeyDiscoveryView | Anahtar keşfi | `KeyDiscoveryView.swift` |
| ProximityCalibrationSheet | Yakınlık kalibrasyonu | `ProximityCalibrationSheet.swift` |
| ScenarioGuideSheet | Senaryo rehberi | `ScenarioGuideSheet.swift` |
| FirstRunSheet | İlk açılış onboarding | `FirstRunSheet.swift` |
| DesignPreviewView | Tasarım önizleme (debug) | `DesignPreviewView.swift` |
| QuickStartView | Sürüş yetkilendirme | `QuickStartView.swift` |
| CommandView | Detaylı BLE komutları + tanı | `CommandView.swift` |
| DiscoveryView | Cihaz keşfi | (sheet) |

### Push navigation (NavigationLink)
| Hedef | Dosya |
|---|---|
| VehicleDetail | `ToqdasApp.swift` |
| ServiceView | `ServiceView.swift` |
| DriveExperienceView | `DriveExperienceView.swift` |
| ChargingStationsView | `ChargingStationsView.swift` |
| TicketNotesView | `AccountCenterView.swift` |

---

## 2. Ekran envanteri

### Giriş & oturum
| Ekran | Dosya | Amaç |
|---|---|---|
| LoginView | `App/LoginView.swift` | OAuth2 PKCE ile giriş |
| FirstRunSheet | `App/FirstRunSheet.swift` | İlk açılış onboarding |

### Ana ekran
| Ekran | Dosya | Amaç |
|---|---|---|
| GarageView | `App/ToqdasApp.swift` | Root navigasyon, oturum kontrolü |
| DashboardView | `App/DashboardView.swift` | Ana dashboard (4 tab) |
| DashboardHeader | `App/Dashboard/DashboardHeader.swift` | Araç seçici, durum özeti |
| VehicleVisualCard | `App/Dashboard/VehicleVisualCard.swift` | Araç görseli + kilit durumu |
| VehiclePhotoPicker (planlı) | `App/Dashboard/VehiclePhoto*` | VIN başına yerel araç fotoğrafı seç/kaldır (F-VEH-05) |
| VehicleHealthCard | `App/Dashboard/VehicleHealthCard.swift` | Sağlık metrikleri |
| ClimateCard | `App/Dashboard/ClimateCard.swift` | Klima kontrolü |
| PremiumControlsSection | `App/Dashboard/PremiumControlsSection.swift` | Hızlı işlem butonları |
| QuickActionButton | `App/Dashboard/QuickActionButton.swift` | Tekil aksiyon butonu |
| BLESetupGuideSheet | `App/Dashboard/BLESetupGuideSheet.swift` | BLE kurulum rehberi |

### Araç yönetimi
| Ekran | Dosya | Amaç |
|---|---|---|
| VehicleDetail | `App/ToqdasApp.swift` | Araç detay bilgileri |
| EmptyGarage | `App/ToqdasApp.swift` | Araç yokken boş durum |

### Komut & kontrol
| Ekran | Dosya | Amaç |
|---|---|---|
| CommandView | `App/CommandView.swift` | Detaylı BLE komutları, tanı, anahtar paylaşımı |
| QuickStartView | `App/QuickStartView.swift` | Sürüş yetkilendirme akışı |
| VoiceSheet | `App/VoiceSheet.swift` | Sesli komut arayüzü |
| KeyDiscoveryView | `App/KeyDiscoveryView.swift` | BLE aday tarayıcı |

### Şarj & enerji
| Ekran | Dosya | Amaç |
|---|---|---|
| ChargingStationsView | `App/ChargingStationsView.swift` | EPDK istasyon listesi/harita |
| ChargingBudgetCard | `App/ChargingBudgetCard.swift` | Aylık bütçe takibi |

### Sürüş & servis
| Ekran | Dosya | Amaç |
|---|---|---|
| DriveExperienceView | `App/DriveExperienceView.swift` | Sürüş istatistikleri |
| ServiceView | `App/ServiceView.swift` | Servis kartları |
| MaintenanceCard | `App/MaintenanceCard.swift` | Bakım hatırlatıcıları |

### Ayarlar & kalibrasyon
| Ekran | Dosya | Amaç |
|---|---|---|
| ProximityCalibrationSheet | `App/ProximityCalibrationSheet.swift` | Yakınlık kalibrasyonu |
| AccountCenterView | `App/AccountCenterView.swift` | Bildirim/ticket/abonelik |

### Yardımcı
| Ekran | Dosya | Amaç |
|---|---|---|
| DesignPreviewView | `App/DesignPreviewView.swift` | Tasarım sistemi önizleme |
| ScenarioGuideSheet | `App/ScenarioGuideSheet.swift` | Senaryo rehberi |
| ErrorBanner | `App/ErrorBanner.swift` | Hata gösterimi |

---

## 3. Kullanıcı akışları

### A. Giriş akışı
```
LoginView → GarageModel.login() → LoginCoordinator (ASWebAuth)
  → ToggAPI.login() → vehicles() → DashboardView
```

### B. Araç seçimi
```
Header selector → GarageModel.select(vin) → applySelectionChange()
  → link.configure(vin) → BLE bağlan → telemetri gelir → commandsReady
```

### C. Manuel kilit/cam
```
QuickAction/CommandView → ble.lock()/unlock()/windowsClose()
  → sendCommand() → gate kontrolü (READY + taze telemetri)
  → command nonce → imzalı komut → ACK → doğrulama (telemetri)
  → VehicleCommandStatusStore.save() → widget/saat güncelle
```

### D. Yakınlık otomasyonu
```
RSSI örneği → ProximityGate.update() → approached/departed
  → proximityGuard.decideApproach() → sendUnlock/sendLock
  → ble.unlock()/lock() → otomatik komut bildirimi
  → telemetri doğrulama (180 sn pencere)
  → araç 30 sn'de kendi kilitlerse → 32 sn'de yeniden aç (grace 90 sn)
```

### E. Şarj akışı
```
Energy tab → canlı şarj gözlemi (telemetri) → şarj hedefi seç
  → bütçe takibi → EPDK istasyon listesi
```

### F. Anahtar paylaşımı
```
CommandView → paylaşım daveti → ToggAPI.acceptSharedKeyInvitation()
  → readSharedCertificate() → sertifika cache → BLE pairing
```

### G. Sürüş yetkilendirme
```
QuickStartView → driveAuthorize() (kod 14) → 30 sn pencere
  → araç Start/Stop → hazır modu (powerState == 4)
```

### H. Araç fotoğrafı (F-VEH-05, planlı)
```
DashboardView (vehicle tab) → VehicleVisualCard/hero → "Fotoğraf ekle/değiştir"
  → PhotosPicker (iOS 16+, izin istemez) → downscale/compress
  → VehiclePhotoStore (VIN başına yerel dosya) → UI güncelle
  → "Kaldır" → store sil → varsayılan görsel
```

---

## 4. Widget & Watch

### Widget (salt okunur)
- `Widget/ToqdasWidget.swift` — kilit, batarya, menzil snapshot
- `VehicleWidgetSnapshot` — veri modeli
- Komut göndermez, yalnız görüntüleme

### Watch
- `Watch/ToqdasWatchApp.swift` — WatchGarageView (ana ekran)

### Discovery / iyileştirme
- `App/DashboardView` — Watch kurulum durumu kartı (FD-WCH-01)
- `App/CommandView` veya Ayarlar — Cihaz içi tanı özeti (FD-DIAG-01)
- `App/DashboardView+Bluetooth.swift` — Geçersiz kalibrasyon gerekçesi (IMP-PRX-02)
- `App/ReadOnlyIntents.swift` — Son komut salt okunur intent (FD-SIRI-01)

### Live Activity (POC)
- `Widget/ToqdasWidget` bundle'a Live Activity extension (FD-LA-01) [POC-GEREKLİ]
- `App/CommandView` — Son komut salt okunur intent (FD-SIRI-01)
- `App/CommandView` veya Ayarlar — Cihaz içi tanı özeti (FD-DIAG-01)
- `App/DashboardView+Bluetooth.swift` — Geçersiz kalibrasyon gerekçesi (IMP-PRX-02)

### Live Activity (POC)
- `Widget/ToqdasWidget` bundle'a Live Activity extension (FD-LA-01) [POC-GEREKLİ]
- `Shared/WatchLink.swift` — iPhone ↔ Watch WCSession/applicationContext
- `Core/WatchSnapshot.swift` — gösterim snapshot’ı (VIN/anahtar/token taşınmaz)
- `Core/WatchSoundPolicy.swift` — ses/haptik kararları
- `Watch/Widget/ToqdasWatchWidget.swift` — complication/widget

**EPIC-WUI-01 planlanan görsel hiyerarşi:**
- **Hero:** araç adı + kilit durumu ikon/renk + tazelik rozeti
- **Durum bandı:** bağlantı/ready/telemetri yaşı; arka plan normal durumu alarm değil
- **Metrik grid:** batarya, menzil, sıcaklık, bagaj, 12V, km (eksik değer `—`)
- **Ana aksiyonlar:** Kilitle/Aç (büyük dokunma alanı, onay akışı korunur)
- **İkincil:** Yakınlık otomasyonu, ses/bildirim ayarları, son komut sonucu
- **State’ler:** loading/no-snapshot, fresh+ready, fresh+not-ready, stale (>=45 sn), unreachable, recovering, command error

**Kısıtlar:** Watch komutları iPhone üzerinden iletilir; `ready + taze telemetri + bilinen kilit durumu` kuralı korunur. Watch doğrudan BLE’ye bağlanmaz.

---

## 5. Deep link / Shortcuts

- `CarShortcuts.swift` — Siri/Shortcuts ile kilit/bagaj/sürüş komutları
- `ShortcutLink.swift` — URL → action dönüşümü
- `ReadOnlyIntents.swift` — salt okunur Siri intent'leri
- `ToqdasApp.swift` → `.onOpenURL` → `model.handleShortcutCommand(action)`
EOF
echo "written"