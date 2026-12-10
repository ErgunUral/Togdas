# Teknik uygulanabilirlik (discovery)

**Tarih:** 25.11.2026

## Değerlendirme yöntemi

Her özellik için: mevcut altyapıyla uyumluluk, gerekli API, bağımlılık, güvenlik riski, performans, pil etkisi, geliştirme zorluğu.

## Özellik bazlı değerlendirmeler

### IMP-PRX-02 — Geçersiz kalibrasyon gerekçesi görünür
- **Uyumluluk:** READY. `ProximityCalibration.isValid` mevcut.
- **API:** Yok, yerel.
- **Bağımlılık:** ProximityCalibration, DashboardView+Bluetooth.
- **Güvenlik:** Düşük.
- **Performans:** Düşük.
- **Pil:** Düşük.
- **Zorluk:** XS.
- **Durum:** READY.

### IMP-PRX-01 — Yakınlık döngüsü guard kalıcılığı
- **Uyumluluk:** READY. `ProximityCycleGuard` mevcut.
- **API:** Yok, yerel.
- **Bağımlılık:** ProximityCycleGuard, ProximityViewModel.
- **Güvenlik:** Düşük.
- **Performans:** Düşük.
- **Pil:** Düşük.
- **Zorluk:** S.
- **Durum:** READY.

### FD-WCH-01 — Saat kurulum durumu
- **Uyumluluk:** READY. `toqdas.watch.sync.v1` UserDefaults'da var.
- **API:** Yok, yerel okuma.
- **Bağımlılık:** WatchLink, UserDefaults.
- **Güvenlik:** Düşük.
- **Performans:** Düşük.
- **Pil:** Düşük.
- **Zorluk:** S.
- **Durum:** READY.

### FD-DIAG-01 — Cihaz içi tanı özeti
- **Uyumluluk:** READY. BLEDiagnosticReport ve WatchDiagnostics var.
- **API:** Yok, yerel okuma.
- **Bağımlılık:** BLEDiagnosticReport, WatchDiagnostics.
- **Güvenlik:** Düşük. PII yazılmaz.
- **Performans:** Düşük.
- **Pil:** Düşük.
- **Zorluk:** S.
- **Durum:** READY.

### FD-SIRI-01 — Son komut salt okunur intent
- **Uyumluluk:** READY. `VehicleCommandStatusStore` var.
- **API:** AppIntents (mevcut).
- **Bağımlılık:** VehicleCommandStatusStore, ReadOnlyIntents.
- **Güvenlik:** Düşük.
- **Performans:** Düşük.
- **Pil:** Düşük.
- **Zorluk:** S.
- **Durum:** READY.

### FD-LA-01 — Live Activity
- **Uyumluluk:** EXTENSION. ActivityKit gerekli.
- **API:** ActivityKit, WidgetKit.
- **Bağımlılık:** WidgetRefreshPolicy, WatchSnapshot.
- **Güvenlik:** Düşük.
- **Performans:** Orta.
- **Pil:** Orta.
- **Zorluk:** M.
- **Durum:** [POC-GEREKLİ]. Entitlement ve iOS 16.1+ hedefi kontrol edilmeli.

### FD-FOCUS-01 — Sürüş odağında yakınlığı duraklatma
- **Uyumluluk:** RESEARCH. FocusFilterIntent API.
- **API:** FocusFilterIntent, AppIntents.
- **Bağımlılık:** ProximityViewModel.
- **Güvenlik:** Düşük.
- **Performans:** Düşük.
- **Pil:** Düşük.
- **Zorluk:** M.
- **Durum:** [POC-GEREKLİ].

## Desteklenmeyen / engellenen

| Özellik | Neden |
|---|---|
| Arka planda kapı komutu | iOS uyanma garantisi yok. Mevcut monitör komut göndermez. |
| Android ProximityService taşıma | Platform desteklemez. |
| Komut kuyruğu ve retry | İnvariant. |
| LLM ile komut | Ses kümesi kapalı. |
| Widget/complication komutu | Salt okunur invariant. |
| CarPlay | [BAĞIMLILIK] Entitlement ve araç protokolü yok. |
| Çevrimdışı komut kuyruğu | İnvariant. |
| StandBy widget | [POC-GEREKLİ] iOS 17+ özgü. |