# Toqdas iOS — Test Matrix

**Tarih:** 23.11.2026

| Feature | Unit | Integration | UI | Smoke | Regression | Durum |
|---|---|---|---|---|---|---|
| BLE/Connection | Var | Kısmi | Var (smoke) | Var | Var | Unit Pass, UI Not Run |
| Komut Kapısı/Receipt | Var | - | Var | Var | Var | Unit Pass |
| Proximity | Var | - | Kısıtlı | Var | Var | Unit Pass |
| Klima | Var | - | Kısıtlı | Kısmi | Var | Unit Pass |
| Şarj/Bütçe | Var | - | - | - | Var | Unit Pass |
| Anahtar/Sertifika | Var | Kısmi | - | - | Var | Unit Pass |
| Watch/Widget | Var | - | - | Kısmi | Var | Unit Pass |
| Dashboard/VM | Var | - | Var | Var | Var | Unit Pass |
| F-VEH-05 Araç Fotoğrafı | Var (6) | - | Not Run | Var (store) | Var | Unit Pass, UI Manual |
| Erişilebilirlik | - | - | Var | Kısmi | Var | Not Run bu tur |

## Kanıt

- `swift test --no-parallel`: **660/0 pass**
- `xcodebuild ... build`: **BUILD SUCCEEDED**
