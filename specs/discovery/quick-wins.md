# Quick Wins

**Tarih:** 25.11.2026

## Quick Wins (yüksek değer, düşük maliyet)

| Sıra | ID | Özellik | Efor | Kullanıcı değeri | Teknik uygulanabilirlik | Açıklama |
|---:|---|---|---|---:|---:|---|
| 1 | IMP-PRX-02 | Geçersiz kalibrasyon gerekçesi görünür | XS | 7 | 9 | Anahtar neden kilitli sürekli yazılsın |
| 2 | IMP-PRX-01 | Yakınlık döngüsü guard kalıcılığı | S | 8 | 8 | Oturum yenilenmesinde farSeenInCycle korunsun |
| 3 | FD-WCH-01 | Saat kurulum durumu | S | 7 | 9 | `toqdas.watch.sync.v1` okuma |
| 4 | FD-DIAG-01 | Cihaz içi tanı özeti | S | 6 | 8 | BLEDiagnosticReport, WatchDiagnostics |
| 5 | IMP-PRX-03 | ProximityCycleGuard kalıcılığı | S | 6 | 8 | UserDefaults'a yaz |
| 6 | FD-SIRI-01 | Son komut salt okunur intent | S | 5 | 9 | VehicleCommandStatusStore okuma |
| 7 | NF-11 | Şarj maliyeti hesaplama | S | 6 | 7 | kWh × birim fiyat |
| 8 | NF-16 | Park süresi hatırlatıcısı | S | 6 | 7 | Park süresi X saati aştığında bildirim |
| 9 | NF-28 | Şarj tamamlanma bildirimi | S | 6 | 8 | Hedefe ulaşıldığında bildirim |
| 10 | NF-45 | Biyometrik doğrulama | S | 6 | 7 | Face ID ile komut onayı |

## Quick Win kriterleri

- Efor: XS veya S
- Kullanıcı değeri: ≥ 5
- Teknik uygulanabilirlik: ≥ 7
- Güvenlik riski: Düşük
- Bağımlılık: Mevcut altyapı

## Uygulama sırası

1. IMP-PRX-02 (XS, en düşük efor)
2. IMP-PRX-01 (S, en yüksek kullanıcı değeri)
3. FD-WCH-01 (S, en yüksek teknik uygulanabilirlik)
4. FD-DIAG-01 (S)
5. IMP-PRX-03 (S)
6. FD-SIRI-01 (S)
7. NF-11 (S)
8. NF-16 (S)
9. NF-28 (S)
10. NF-45 (S)