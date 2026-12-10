# Migration planı

**Tarih:** 25.11.2026

## Mevcut migration geçmişi

- Faz A: DashboardView bölünmesi (8 alt tip).
- Faz B1: NotificationDedupe + AuxiliaryBatteryHistoryStore.
- Faz B2: ProximitySettings + ClimateSettings.
- Faz B3: NotificationPoster.
- Faz D1: KeyDiscoveryPolicy.
- Faz D2: KeyDiscoverySession + KeyDiscoveryView.
- Faz 3: ViewModel çıkarımı (Proximity, Climate, Dashboard).
- Faz 4: Swift 6 migrasyonu.
- F-VEH-05: Araç fotoğrafı.

## Önerilen migration adımları

| Sıra | Migration ID | Değişiklik | Efor | Risk |
|---:|---|---|---|---|
| 1 | MIG-01 | ADR kayıtları oluştur | S | Düşük |
| 2 | MIG-02 | Modül bağımlılık kuralları dokümante et | S | Düşük |
| 3 | MIG-03 | Architecture fitness functions ekle | M | Orta |
| 4 | MIG-04 | View-ViewModel sınırlarını netleştir | M | Orta |

## Geri alma stratejisi

- Her adım geri alınabilir.
- Her adımda build + test çalıştır.
- Başarısız adımda dur ve analiz et.