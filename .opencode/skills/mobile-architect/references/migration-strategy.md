# Migration stratejisi

## Aşamalı migration

Big Bang migration yaklaşımını varsayılan olarak önerme.

Çalışan fonksiyonların korunmasını, aşamalı geçişi ve geri alınabilir değişiklikleri önceliklendir.

Her migration adımı için:

- Migration ID
- Current State
- Target State
- Required Changes
- Affected Modules
- Dependencies
- Backward Compatibility
- Regression Risk
- Rollback Strategy
- Validation Criteria
- Estimated Effort
- Implementation Order

## Migration planı formatı

```markdown
# Migration Plan

**Tarih:** YYYY-MM-DD

## Özet
- Mevcut durum: Açıklama
- Hedef durum: Açıklama
- Toplam adım: N

## Migration adımları

| Sıra | Migration ID | Değişiklik | Efor | Risk | Geri alma |
|---:|---|---|---|---|---|
| 1 | MIG-001 | Açıklama | S | Düşük | git checkout |

## Geri alma stratejisi
- Her adım geri alınabilir.
- Her adımda build + test çalıştır.
- Başarısız adımda dur ve analiz et.
```

## Migration kuralları

1. Aşamalı geçiş yap.
2. Her adımda build ve test çalıştır.
3. Geri alınabilir değişiklikler.
4. Kullanıcı onayı gerekli.
5. Big Bang yasak.
6. Çalışan fonksiyonları koru.

## Toqdas migration geçmişi

- Faz A: DashboardView bölünmesi (8 alt tip).
- Faz B1: NotificationDedupe + AuxiliaryBatteryHistoryStore.
- Faz B2: ProximitySettings + ClimateSettings.
- Faz B3: NotificationPoster.
- Faz D1: KeyDiscoveryPolicy.
- Faz D2: KeyDiscoverySession + KeyDiscoveryView.
- Faz 3: ViewModel çıkarımı (Proximity, Climate, Dashboard).
- Faz 4: Swift 6 migrasyonu.
- F-VEH-05: Araç fotoğrafı.

Tüm migration'lar aşamalı ve geri alınabilir.