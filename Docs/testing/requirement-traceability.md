# Toqdas iOS — Requirement Traceability

**Proje:** ToqdasIOS
**Tarih:** 21.11.2026

---

## 1. Feature → Test izlenebilirliği (özet)

| Feature ID | Feature | Test Dosyası | Test ID | Otomasyon |
|---|---|---|---|---|
| F-BLE-04 | Komut kapısı | `BLECommandPolicyTests` | TC-BLE-001..005 | Automated |
| F-BLE-05 | Yeniden bağlanma | `BleReconnectPolicyTests` | TC-RECONN-001..002 | Automated |
| F-BLE-06 | Kopma yönetimi | `LockVerificationPolicyTests` | TC-LOCK-002 | Automated |
| F-LOCK-06 | Kilit doğrulama | `BleConnectionTests` | TC-LOCK-001..003 | Automated |
| F-PROX-01 | Yakınlık algılama | `ProximityAutomationTests` | TC-PROX-001..003 | Automated |
| F-PROX-05 | Kalibrasyon | `ProximityAutomationTests` | TC-PROX-004 | Automated |
| F-PROX-09 | 30 sn yeniden açma | `ProximityAutomationTests` | TC-PROX-005 | Automated |
| F-PROX-10 | 90 sn grace | `ProximityAutomationTests` | TC-PROX-006 | Automated |
| F-DASH-05 | Komut durumu | `VehicleCommandStatusTests` | TC-VCMD-001..002 | Automated |
| F-DASH-01 | Dashboard | `ToqdasFlowTests`, `ToqdasAccessibilityAuditTests` | TC-UI-001, TC-UI-003 | Automated |
| F-DRV-02 | Sürüş yetkilendirme | `QuickStartPolicyTests` | — | Automated |
| F-KEY-04 | Anahtar keşfi | `KeyDiscoveryPolicyTests` | — | Automated |
| F-PROX-08 | Geofence | `GeofencePolicyTests` | — | Automated |
| F-PROX-04 | Uzaklaşınca bilet | `DeferredLockTicketTests` | — | Automated |

---

## 2. Gereksinim → Test eşleşmesi

| Gereksinim (feature-plan.md) | Test Dosyası | Test Sayısı | Kapsam |
|---|---|---|---|
| F-BLE-01..08 | `BleConnectionTests` | — | BLE bağlantı, handshake, komut |
| F-LOCK-01..06 | `BleConnectionTests`, `BLECommandPolicyTests` | — | Kilit, cam, bagaj |
| F-PROX-01..10 | `ProximityAutomationTests`, `ProximityCycleGuardTests` | 11+ | Yakınlık |
| F-VOICE-01..04 | `VoiceCommandParserTests`, `VoiceCommandPolicyTests` | — | Sesli komut |
| F-CHG-01..05 | — | 0 | **Eksik** |
| F-DRV-01..03 | `QuickStartPolicyTests` | — | Sürüş |
| F-KEY-01..05 | `KeyDiscoveryPolicyTests` | — | Anahtar |
| F-MAINT-01..03 | — | 0 | **Eksik** |
| F-WGT-01..03 | — | 0 | **Eksik** |
| F-SET-01..04 | `ProximitySettingsTests` | 7 | Ayarlar |
| F-DIAG-01..03 | — | 0 | **Eksik** |

---

## 3. Kapsam özeti

| Metrik | Değer |
|---|---|
| Toplam feature | 62 |
| Test edilen feature | ~40 |
| Test edilmeyen feature | ~22 (çoğunlukla UI/API entegrasyonu) |
| Otomasyon kapsamı | ~65% |
| Manuel test kapsamı | ~15% (saha testleri) |
| Kapsam dışı | ~20% (widget, watch, tanı) |

---

## 4. Eksik test alanları (öncelik sırası)

1. **API entegrasyon testleri** (ToggAPI mock) — Yüksek
2. **BLE handshake simülasyonu** — Orta
3. **App birim test target'ı** — Yüksek
4. **Widget snapshot testi** — Düşük
5. **Proximity saha testi** — Yüksek (manuel)
6. **EPDK istasyon testi** — Düşük
EOF
echo "written"