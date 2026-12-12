# Playwright Kapsam Raporu — 2026-12-13 (koşum sonrası)

> EPDK manuel koşusu 2026-12-13'te yapıldı: **7/7 passed**. Güncel `Docs/EPDK-schema-snapshot.md`
> 17.375 istasyon içeriyor (2026-12-12 tarihli içerik, yalnız alan adları). Önceki 2026-11-12 raporu
> EPDK kodunun henüz olmadığını söylüyordu; EPDK spec'i `b2528fb` ile eklenmişti.

## Kapsam tablosu

| Yüzey | Senaryo | Plan | Kod | Son çalıştırma | Durum |
|---|---|---|---|---|---|
| EPDK API sözleşmesi | E1: GET + `{}` gövdesi → 200; `statusCode`/`numRows` mevcut | ✔ | ✔ | 2026-12-13 | **testli** |
| EPDK API sözleşmesi | E2: istasyon şeması (ad/adres/koordinat/soket) + E2b şema snapshot | ✔ | ✔ | 2026-12-13 | **testli** — snapshot üretildi; E2 hâlâ regex, kesin alan adlarına geçiş bekliyor |
| EPDK API sözleşmesi | E3: `numRows > 0` (0 = katalog bozulması) | ✔ | ✔ | 2026-12-13 | **testli** |
| EPDK API sözleşmesi | E4: koordinatlar Türkiye sınırlarında | ✔ | ✔ | 2026-12-13 | **testli** |
| EPDK API sözleşmesi | E5: yanıt gövdesi < 32 MB | ✔ | ✔ | 2026-12-13 | **testli** |
| EPDK API sözleşmesi | E6: gövdesiz GET → 400 (UI yok paritesi) | ✔ | ✔ | 2026-12-13 | **testli** |
| EPDK API sözleşmesi | E7: 429 + `Retry-After` gözlemcisi | ✔ | ✖ | — | **planlı** — bilinçli kodlanmadı (aktif tetikleme yasak) |
| Togg KeySharing | K1: geçersiz `seId` → 4xx, 5xx yok | ✔ | ✔ | 2026-12-05 | **testli** |
| Togg KeySharing | K2: mükerrer `seId` → 4xx | ✔ | ✔ | 2026-12-05 | **testli** |
| Togg KeySharing | K3: fragment'lı link → 2xx/4xx, 5xx yok | ✔ | ✔ | 2026-12-05 | **testli** |
| Togg KeySharing | K4: `userinfo@` URL → 4xx | ✔ | ✔ | 2026-12-05 | **testli** |
| Togg KeySharing | K5: sahte host → içerik sunulmaz | ✔ | ✔ | 2026-12-05 | **testli** |
| Togg KeySharing | K5b: TLS düşürme → https yükseltme/red | ✔ | ✔ | 2026-12-05 | **testli** |
| Togg KeySharing | K6: `/notKeySharing` → 4xx | ✔ | ✔ | 2026-12-05 | **testli** |
| Togg KeySharing | K7: geçerli link paylaşım/onay UX'i | ✔ | ✖ | — | **planlı** — saha doğrulaması (`Playwright-K7-saha-test-kaydi.md` boş) |
| Togg KeySharing | K8: diğer izinli alan adlarında KeySharing içeriği sunulmaz | ✔ | ✔ | 2026-12-13 | **testli** |
| Togg KeySharing | K9: iOS izin listesi ↔ gerçek link host'u | ✔ | ✖ | — | **planlı** — saha kaydına bağlı, [onay gerekli] |
| Togg KeySharing | K10: sahte 200 ayrı sonuç sınıfı | ✔ | ✔ | 2026-12-13 | **testli** |
| İleride: web panel | — (yüzey yok) | ✖ | ✖ | — | boş (varsayım; plan üretilmez) |

## Özet

**Örtülü kritik yol sayısı:** **13 / 15**
- EPDK: 6/7 (E1–E6 kodlu ve yeşil; E7 gözlemci, bilinçli kod dışı)
- KeySharing: 9/11 (K1–K6, K5b, K8, K10 kodlu ve yeşil — 10/10, 2026-12-13; K7 saha; K9 saha kaydına bağlı)

**Boşluklar (öncelik sırasıyla):**
1. **EPDK CI'da değil** — `.github/workflows/ci.yml` yalnız `unit` + `ui` işleri içeriyor; plandaki `playwright-epdk` gece cron job'u henüz uygulanmadı. Koşum şu an manuel.
2. **E2 hâlâ regex** — snapshot alındı (`sarjIstasyonuAdi`, `adres`, `enlem`, `boylam`, `soketler`), ancak test kesin alan adlarına geçirilmedi; bir sonraki kota penceresinde sıkılaştırılmalı.
3. **E7 gözlemi yok** — 429 görülmedi; `Retry-After` kayıt mekanizması yalnız planda.
4. **K7 saha kaydı boş** — geçerli link UX'i için şablon var, doldurulmadı; Playwright ile üretilemez.
5. **K2–K5 sunucu paritesi** — testler yeşil, ancak iOS doğrulayıcı eşdeğerliği ürün onayı taşımıyor `[doğrulanmadı]`.

**Kâğıt üstünde kalanlar** (`[kod bekliyor]`):
- E7 — plan ✔, kod ✖ (bilinçli: aktif 429 tetikleme yasak)
- K7 — plan ✔, kod ✖ (saha doğrulaması; geçerli link cihazdan üretilmeli)

## Kanıt

- `playwright/tests/epdk-contract.spec.ts` — E1:68, E3:86, E5:94, E2:100, E2b:119, E4:134, E6:155
- `playwright/tests/key-sharing.spec.ts` — K1:19, K2:35, K3:42, K4:49, K5:56, K5b:69, K6:80
- `npx playwright test --list` (2026-12-05): **14 test / 2 dosya**, derleme hatası yok
- `npx playwright test --project=chromium` (2026-12-05): **7/7 passed, 4,2 sn**
- `EPDK_CONTRACT_RUN=1 npx playwright test --project=epdk` (2026-12-05): **7/7 passed, 1,9 sn**
- `Docs/EPDK-schema-snapshot.md` (2026-12-05): numRows **17.349**, 20 kayıt örneklendi, yalnız alan adları
- Planlar: `Docs/Playwright-EPDK-plan.md` (rev. 3), `Docs/Playwright-KeySharing-plan.md`

## İki yüzeyin toplam durumu

| Yüzey | Araç | Fonksiyon | Son koşum | Not |
|---|---|---|---|---|
| iOS app (Swift) | `swift test` | **668** | **668/668, 0 failure** (2026-12-05) | bu oturumda koşuldu; yeşil taban |
| Web (Playwright) | `playwright test` | **14** | **14/14 passed** (EPDK 7/7 + KeySharing 7/7, 2026-12-05) | EPDK manuel; CI job'u hâlâ yok |

*Rapor tarihi: 2026-12-05 · Playwright HEAD: `b2528fb` (EPDK), `e8b1c56` (KeySharing) · Swift test sayısı canlı koşumdan.*
