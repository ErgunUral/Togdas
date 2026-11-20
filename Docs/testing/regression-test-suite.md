# Toqdas iOS — Regression Test Suite

**Proje:** ToqdasIOS
**Tarih:** 21.11.2026

---

## 1. Regression kapsamı

Mevcut işlevlerin korunduğunu doğrular. Her değişiklik sonrası çalıştırılır.

## 2. Regression test grupları

### A. BLE & Komut
| Test ID | Test | Dosya |
|---|---|---|
| REG-BLE-01 | Komut kapısı (READY + taze telemetri) | `BLECommandPolicyTests` |
| REG-BLE-02 | Yeniden bağlanma backoff | `BleReconnectPolicyTests` |
| REG-BLE-03 | Kopma yönetimi | `LockVerificationPolicyTests` |
| REG-BLE-04 | BLE handshake | `BleConnectionTests` |

### B. Yakınlık
| Test ID | Test | Dosya |
|---|---|---|
| REG-PROX-01 | ProximityGate (yakın/uzak) | `ProximityAutomationTests` |
| REG-PROX-02 | CycleGuard (tek bilet, 30 sn) | `ProximityCycleGuardTests` |
| REG-PROX-03 | Kalibrasyon | `ProximityAutomationTests` |
| REG-PROX-04 | AutoUnlockReverify | `ProximityAutomationTests` |

### C. Politikalar
| Test ID | Test | Dosya |
|---|---|---|
| REG-POL-01 | VoiceCommandPolicy | `VoiceCommandPolicyTests` |
| REG-POL-02 | VoiceCommandParser | `VoiceCommandParserTests` |
| REG-POL-03 | QuickStartPolicy | `QuickStartPolicyTests` |
| REG-POL-04 | KeyDiscoveryPolicy | `KeyDiscoveryPolicyTests` |
| REG-POL-05 | GeofencePolicy | `GeofencePolicyTests` |
| REG-POL-06 | AuxiliaryBatteryPolicy | `AuxiliaryBatteryPolicyTests` |

### D. Store'lar
| Test ID | Test | Dosya |
|---|---|---|
| REG-STORE-01 | VehicleCommandStatus | `VehicleCommandStatusTests` |
| REG-STORE-02 | ProximitySettings | `ProximitySettingsTests` |
| REG-STORE-03 | ChargingSessionStore | `ChargingSessionStoreTests` |

### E. UI
| Test ID | Test | Dosya |
|---|---|---|
| REG-UI-01 | Erişilebilirlik denetimi | `ToqdasAccessibilityAuditTests` |
| REG-UI-02 | Navigation akışları | `ToqdasNavigationTests` |
| REG-UI-03 | Komut akışları | `ToqdasCommandTests` |

---

## 2. Regression test çalıştırma

```bash
# Tüm birim testler
swift test --no-parallel

# UI regression
xcodebuild test -project Toqdas.xcodeproj -scheme Toqdas \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  -derivedDataPath build \
  -only-testing:ToqdasUITests
```

---

## 3. Başarı kriterleri

- 654+ birim test yeşil.
- 14 UI test yeşil.
- 0 flaky test.
- Build başarılı.
EOF
echo "written"