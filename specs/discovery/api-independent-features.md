# API bağımsız özellikler

**Tarih:** 25.11.2026

## Yeni API gerektirmeyen özellikler

Aşağıdaki özellikler yeni araç API'si gerektirmeden cihaz üzerinde geliştirilebilir. Mevcut veri ve iş kuralları kullanılır.

### 1. Yakınlık döngüsü guard kalıcılığı (IMP-PRX-01)
- **Gerekli API:** Yok
- **Mevcut veri:** ProximityCycleGuard (bellek)
- **Uygulanabilirlik:** READY

### 2. Geçersiz kalibrasyon gerekçesi görünür (IMP-PRX-02)
- **Gerekli API:** Yok
- **Mevcut veri:** ProximityCalibration.isValid
- **Uygulanabilirlik:** READY

### 3. Saat kurulum durumu (FD-WCH-01)
- **Gerekli API:** Yok
- **Mevcut veri:** toqdas.watch.sync.v1
- **Uygulanabilirlik:** READY

### 4. Cihaz içi tanı özeti (FD-DIAG-01)
- **Gerekli API:** Yok
- **Mevcut veri:** BLEDiagnosticReport, WatchDiagnostics
- **Uygulanabilirlik:** READY

### 5. Son komut salt okunur intent (FD-SIRI-01)
- **Gerekli API:** Yok
- **Mevcut veri:** VehicleCommandStatusStore
- **Uygulanabilirlik:** READY

### 6. Yakınlık döngüsü guard kalıcılığı (IMP-PRX-03)
- **Gerekli API:** Yok
- **Mevcut veri:** ProximityCycleGuard, StorageKeys
- **Uygulanabilirlik:** READY

### 7. Kişiselleştirilebilir ana ekran
- **Gerekli API:** Yok
- **Mevcut veri:** DashboardCustomization
- **Uygulanabilirlik:** READY

### 8. Favori işlemler
- **Gerekli API:** Yok
- **Mevcut veri:** UserDefaults
- **Uygulanabilirlik:** READY

### 9. Hızlı erişim menüsü
- **Gerekli API:** Yok
- **Mevcut veri:** Mevcut komutlar
- **Uygulanabilirlik:** READY

### 10. Gelişmiş onboarding
- **Gerekli API:** Yok
- **Mevcut veri:** FirstRunSheet
- **Uygulanabilirlik:** READY

### 11. Dark Mode iyileştirme
- **Gerekli API:** Yok
- **Mevcut veri:** ToggTheme
- **Uygulanabilirlik:** READY

### 12. Güvenlik olay geçmişi
- **Gerekli API:** Yok
- **Mevcut veri:** VehicleCommandStatusStore
- **Uygulanabilirlik:** READY

### 13. Gizlilik kontrolleri
- **Gerekli API:** Yok
- **Mevcut veri:** UserDefaults
- **Uygulanabilirlik:** READY

### 14. PDF/CSV rapor dışa aktarma
- **Gerekli API:** Yok
- **Mevcut veri:** BLEDiagnosticReport
- **Uygulanabilirlik:** READY

### 15. Saat komut geçmişi
- **Gerekli API:** Yok
- **Mevcut veri:** WatchSnapshot.lastCommandText
- **Uygulanabilirlik:** READY

### 16. Saat haptic feedback özelleştirme
- **Gerekli API:** Yok
- **Mevcut veri:** WatchSoundPolicy
- **Uygulanabilirlik:** READY

### 17. Şarj tamamlanma bildirimi
- **Gerekli API:** Yok
- **Mevcut veri:** ChargingTargetPolicy
- **Uygulanabilirlik:** READY

### 18. Güvenlik olay geçmişi
- **Gerekli API:** Yok
- **Mevcut veri:** VehicleCommandStatusStore
- **Uygulanabilirlik:** READY

### 19. Hassas veri koruma
- **Gerekli API:** Yok
- **Mevcut veri:** VehiclePhotoStore
- **Uygulanabilirlik:** READY

### 20. Günlük kullanım raporu
- **Gerekli API:** Yok
- **Mevcut veri:** DrivingStats
- **Uygulanabilirlik:** READY

## API gerektiren özellikler

| Özellik | Gerekli API | Durum |
|---|---|---|
| Live Activity | ActivityKit | [POC-GEREKLİ] |
| Control Center Controls | iOS 18+ API | [RESEARCH-REQUIRED] |
| StandBy widget | iOS 17+ | [RESEARCH-REQUIRED] |
| Spotilight | Core Spotlight | [RESEARCH-REQUIRED] |
| iCloud sync | CloudKit | [RESEARCH-REQUIRED] |

## Özet

- API bağımsız özellik: 20
- API gerektiren özellik: 5
- Toplam: 25