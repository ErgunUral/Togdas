# Kök neden analizi

## Metodoloji

1. **Hata mesajını oku** — Yüzeyel neden değil, gerçek nedeni ara.
2. **Yeniden üret** — Hatayı deterministik olarak tekrarla.
3. **Kanıt topla** — Log, crash report, stack trace, git blame, test sonucu.
4. **Hipotez oluştur** — En az 2 alternatif neden düşün.
5. **Hipotezleri test et** — Her birini ayrı ayrı doğrula veya çürüt.
6. **Kök nedeni belirle** — Doğrulanmış nedeni raporla.
7. **Düzeltme planla** — Minimum değişiklikle maksimum etki.
8. **Doğrula** — Build, test, regresyon.

## HEAL-ID formatı

`HEAL-YYYYMMDD-NNN` (örn: `HEAL-20261125-001`)

## Kök neden analizi tablosu

| Alan | Açıklama |
|---|---|
| Issue ID | HEAL-ID |
| Issue Title | Hatanın kısa tanımı |
| Issue Category | Build / Runtime / Concurrency / UI / Network / Watch / Memory / Security / Test |
| Severity | CRITICAL / HIGH / MEDIUM / LOW / INFO |
| Priority | P0 / P1 / P2 / P3 |
| Affected Platform | iOS / watchOS / Her ikisi |
| Affected Feature | Etkilenen özellik |
| Affected Screen | Etkilenen ekran |
| Source File | Kaynak dosya yolu |
| Class / Struct | Sınıf veya struct adı |
| Method | Metod adı |
| Error Message | Hata mesajı |
| Reproduction Steps | Tekrar üretme adımları |
| Expected Result | Beklenen sonuç |
| Actual Result | Gerçek sonuç |
| Root Cause | Kök neden |
| Supporting Evidence | Kanıt (log, crash, stack trace) |
| Impact Analysis | Etki analizi |
| Proposed Fix | Önerilen düzeltme |
| Alternative Fix | Alternatif düzeltme |
| Regression Risk | Regresyon riski |
| Security Risk | Güvenlik riski |
| Validation Method | Doğrulama yöntemi |

## Doğrulanamayan kök neden

Kök nedeni doğrulanamayan hataları `[ROOT-CAUSE-UNVERIFIED]` olarak işaretle. Bu durumda:

- Mevcut kanıtları raporla.
- Olası nedenleri listele.
- Kullanıcıdan ek bilgi iste.
- Düzeltme uygulama; önce doğrulama yap.

## Hipotez testi

Her hipotez için:

1. **Kanıt var mı?** Log, crash report, stack trace.
2. **Tekrar üretilebilir mi?** Deterministik adımlar.
3. **Alternatifler elendi mi?** Diğer olası nedenler.

Hipotez çürütüldüğünde kaydet ve bir sonrakine geç. En fazla 3 hipotez test et.

## Git blame analizi

Hatanın ne zaman ve kim tarafından eklendiğini bulmak için:

```bash
git log --oneline -5 -- <file>
git blame -L <start>,<end> <file>
git diff <commit>^..<commit> -- <file>
```

Hatanın son değişikliklerden kaynaklandığını varsayma. Tüm geçmiş kontrol et.

## Kanıt toplama

- Crash log: `~/Library/Logs/DiagnosticReports/`
- OSLog: `os_log`, `Logger`
- Xcode console: simulator/device log
- `devicectl` ile cihaz plist çekme
- `tani-ozet.py` ile tanı özeti
- `.xcresult` bundle inceleme
- Instruments trace dosyası

## Kök neden ve semptom ayrımı

Semptom: "Uygulama çöküyor"  
Kök neden: "Force unwrap nil değer üzerinde"

Semptom: "Komut gönderilmiyor"  
Kök neden: "BLE READY değil, telemetri 15 sn'den eski"

Semptom: "Saat veri almıyor"  
Kök neden: "WCSession activation state .notActivated, iPhone arka planda"

Her zaman kök nedeni raporla, semptomu değil.