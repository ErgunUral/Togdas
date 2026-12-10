# ADR-0002: ProximityCycleGuard kalıcılığı

**Tarih:** 2026-11-25  
**Durum:** ACCEPTED

## Bağlam

`ProximityCycleGuard` bellekte duruyordu. Oturum yenilenince (`requireFreshProximityCycle`) sıfırlanıyordu. Bu, uzaklaşma kanıtı kaybına ve açma guard'ının reddetmesine yol açıyordu.

## Problem

Guard durumu oturum yenilenmesinde kayboluyor. Yeni yaklaşımlar "Yeni uzak-geri yaklaşma kanıtı gerekli" nedeniyle reddediliyor.

## Kısıtlar

- Core modülü SPM testli.
- Mevcut testler kırılmamalı.
- Guard durumu serializable olmalı.

## Karar sürücüleri

- Oturum yenilenmesinde guard korunmalı.
- UserDefaults ile kalıcılık (mevcut pattern).
- Test edilebilirlik.

## Değerlendirilen alternatifler

1. **Bellekte tutma:** Mevcut, oturum yenilenince kaybolur.
2. **UserDefaults:** Kalıcı, test edilebilir.
3. **Keychain:** Aşırı, sadece guard durumu.

## Seçilen karar

`ProximityCycleGuard` Codable yapıldı. `ProximityCycleGuardStore` ile UserDefaults'a yazılır/okunur. Oturum yenilenince store temizlenir (fresh cycle).

## Gerekçe

- Mevcut ProximitySettings pattern'i ile uyumlu.
- Codable ile serializable.
- Test edilebilir (4 birim test).

## Avantajlar

- Guard durumu oturum yenilenmesinde korunur.
- Test edilebilir.
- Mevcut pattern ile uyumlu.

## Dezavantajlar

- UserDefaults'a yazma maliyeti (minimal).
- Oturum yenilenince store temizlenir (fresh cycle).

## Güvenlik etkisi

Guard durumu PII içermiyor. Güvenlik riski yok.

## Performans etkisi

Minimal. UserDefaults yazma/okuma hızlı.

## Test edilebilirlik etkisi

Yüksek. 4 birim test eklendi.

## Migration etkisi

Aşamalı. Mevcut veriler okunmaya devam eder.

## Sonuçlar

Guard kalıcılığı sağlandı. Açma guard'ı artık oturum yenilenmesinde sıfırlanmıyor (fresh cycle hariç).

## Doğrulama kriterleri

- Build başarılı.
- Testler geçiyor (4/4).
- Guard save/load round-trip çalışıyor.

## İlgili feature ID'ler

- IMP-PRX-01, IMP-PRX-03

## İlgili gereksinimler

- US-PRX-002

## Superseded ADR

- Yok.

## Review tarihi

2026-11-25