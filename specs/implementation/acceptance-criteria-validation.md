# Acceptance Criteria Validation

**Tarih:** 25.11.2026

## IMP-PRX-02

| AC | Durum | Kanıt |
|---|---|---|
| Geçersiz kalibrasyon gerekçesi sürekli görünür | PASSED | DashboardView+Bluetooth.swift'de turuncu uyarı etiketi |

## IMP-PRX-01

| AC | Durum | Kanıt |
|---|---|---|
| Guard kalıcılığı oturum yenilenmesinde korunur | PASSED | ProximityViewModel init'de load, mutation'larda save |

## IMP-PRX-03

| AC | Durum | Kanıt |
|---|---|---|
| Guard durumu UserDefaults'a yazılır | PASSED | ProximityCycleGuardStore.save/load/clear |

## FD-WCH-01

| AC | Durum | Kanıt |
|---|---|---|
| Saat kurulum durumu UI'da gösterilir | PASSED | watchSyncStatusCard eklendi |

## FD-DIAG-01

| AC | Durum | Kanıt |
|---|---|---|
| Tanı özeti düz metin olarak gösterilir | PASSED | deviceDiagnosticsCard eklendi |

## FD-SIRI-01

| AC | Durum | Kanıt |
|---|---|---|
| Son komut salt okunur intent eklendi | PASSED | LastCommandIntent + shortcut kaydı |