# EPDK Şarj İstasyonu API Sözleşme Nöbetçisi — Playwright Test Planı — 2026-12-13 (rev. 4)

> **Rev. 4 (2026-12-13):** Plan dosyası onaylanan konumda zaten mevcuttu; yeni dosya açılmadı, revizyon
> yapıldı. 2026-12-12 snapshot'ı (17.375 istasyon) ve 2026-12-13 koşumu (7/7) işlendi. EPDK'nın
> `lisans.epdk.gov.tr` kamu sorgu UI'si ayrı yüzey olarak keşfedildi; reCAPTCHA nedeniyle **kapsam dışı**
> (bkz. §1.1). E2 hâlâ regex; kesin alan adlarına geçiş bir sonraki kota penceresinde.
> **Rev. 3 (2026-12-05):** İlk manuel koşum yapıldı — **7/7 yeşil**, `Docs/EPDK-schema-snapshot.md`
> üretildi (17.349 istasyon). E2'nin kesin alan adlarına geçişi bir sonraki kota penceresine bırakıldı;
> CI job'u henüz yok.
> **Rev. 2 (2026-12-05):** Koşum kapısı, CI job'u, şema snapshot kabulü ve ölçülebilir başarı
> ölçütü eklendi. Önceki sürüm: 2026-11-12.
> Uygulama: `playwright/tests/epdk-contract.spec.ts` · Kapsam: `Docs/Playwright-kapsam.md`.

## 1. Amaç ve kapsam

**Amaç:** iOS UX'inin veri kaynağı olan EPDK kamu kataloğunu (`https://apigateway.epdk.gov.tr/sarjIstasyonlari`)
**API sözleşme nöbetçisi** olarak Playwright ile doğrulamak. Bu bir **web UI planı değildir** —
canlı keşifte doğrulandı: `apigateway.epdk.gov.tr` UI'siz (gövdesiz GET → 400, kök → 404, portal yok);
UX durumları iOS tarafında (`ChargingStationsView`) yaşar.

**Test edilir:** sözleşme alanları, veri kuralları, koordinat sınırı, katalog boyutu, davranışsal yanıt kodları,
şema snapshot'ının üretilmesi.
**Test edilmez:** canlı soket doluluğu/fiyat (katalog bu bilgiyi sağlamaz), geocoding (istemci yapmaz),
konum senaryoları (telefon konumu EPDK'ya gönderilmez — invariant), iOS UI metinleri.

### 1.1 İkinci EPDK yüzeyi — `lisans.epdk.gov.tr` (kapsam dışı)

Keşif (2026-12-13): `https://lisans.epdk.gov.tr/epvys-web/faces/pages/lisans/elektrikSarjAgiIsletmeci/sarjIstasyonuOzetSorgula.xhtml`
kamuya açık bir sorgu UI'sidir (JavaServerFaces/PrimeFaces). Form alanları: İstasyon Adı/No, İl/İlçe,
Şarj Ağı İşletmecisi, Marka, Hizmet Şekli, Yeşil Şarj, Tür, Akıllı Şarj; düğmeler: Sorgula/Temizle/Raporla.
İl→İlçe zinciri (ANKARA→ÇANKAYA) çalışıyor. Ancak `Sorgula` captcha'sız denenince growl uyarısı veriyor:
*"Lütfen 'Ben robot değilim' kutucuğunu işaretleyiniz."* reCAPTCHA v2 checkbox'ı programatik işaretlenemiyor.

**Karar:** Bu yüzey Toqdas veri hattının kaynağı değil ve captcha UI senaryolarını güvenilir otomasyona
kapatıyor; plana UI testi eklenmez. Sorgu sonucu tablosu, soket detayı ve Raporla çıktısı yalnız insan
doğrulamasıyla izlenir. API sözleşmesi (bu plan) tek otomatik katman olarak kalır.

## 2. Kritik yol senaryoları

| # | Senaryo (tek cümle) | Beklenen sonuç | Kanıt / not |
|---|---|---|---|
| E1 | `GET /sarjIstasyonlari` + `{}` gövdesi (iOS `EPDKHTTPGetBodyTransport` tel paritesi) | 200; `statusCode` ve `numRows` alanları mevcut ve tutarlı | `node:https` ile birebir başlıklar; Playwright GET gövdesi taşımaz |
| E2 | Her istasyon kaydında ad/marka/işletmeci/adres/koordinat/soket alanları | Şemaya uyumlu; eksik alan `null`/boş olabilir, **0'a zorlanmaz** | Snapshot 2026-12-12 (17.375 kayıt): `sarjIstasyonuAdi`, `adres`, `enlem`, `boylam`, `soketler`, `marka`, `sarjAgiIsletmecisiUnvan`, `sarjIstasyonuIsletmecisi`, `hizmetSekli`. Test hâlâ regex; kesin alan adlarına geçiş bir sonraki kota penceresinde |
| E3 | `numRows` değeri | > 0; kamu katalogu boş olamaz → `numRows == 0` test **hatasıdır** | 0 = bilgi yok değil, bozulma sinyali |
| E4 | Koordinatlar Türkiye sınırları içinde | ~35,5–42,5°N, ~25,3–45,0°E dışında koordinat bozulma sinyalidir | Repo invariant'ı; ilk 50 kayıt |
| E5 | Yanıt gövde boyutu | 32 MB sınırı altında; ilk gövde ~16 MB | Test timeout'u buna göre (180 sn) |
| E6 | Gövdesiz `GET /sarjIstasyonlari` | 400 (gövdesiz GET reddi — keşifte kanıtlandı) | UI yok paritesi kanıt görevi |
| E7 | 429 + `Retry-After` davranışı | **Aktif tetiklenmez** — yalnız gözlemci; otomatik retry yok | 429 görülürse zaman + `Retry-After` koşum kaydına yazılır; kotayı yenmek için tekrar denenmez |

## 3. Veri kuralları (Invariants)

- Konum hiç gönderilmez; test POST gövdesi sabit `{}` — parametreleştirme/koordinat ekleme yok.
- Test çıktısında VIN/token yok; istasyon adları/adresleri loglanmaz (yalnız sayım + şema anahtarları).
- Eksik alan `—`/`null` meşru; 0'a çevirme **yanıt tarafında olmaz** — test ham alanı doğrular, iOS normalizasyonuna karışmaz.
- Şema snapshot'ı **yalnız alan adları** içerir; hiçbir kayıt değeri, adres, koordinat veya kimlik yazılmaz.
- 429 bir "yeşil" sonuç değildir: skip edilir, kayda geçer, sonraki kota penceresinde yeniden koşulur.

## 4. Ortam ve önkoşullar

### 4.1 Koşum kapısı ve sıklık
- Spec yalnız `EPDK_CONTRACT_RUN=1` ile koşar; env yoksa **tüm spec skip** (kota koruması).
- **Günde en fazla 1 koşum**; paralel koşum yasak. CI'da gece cron + elle tetikleme (`workflow_dispatch`).
- 429 gelirse: test skip, **retry yok**; `Retry-After` ve zaman not edilir; sonraki pencere beklenir.
- Aynı gün hem CI hem elle koşum yapılmaz; koşum kaydı `Docs/Playwright-kapsam.md`'ye işlenir.
- 2026-12-05: manuel koşum yapıldı (7/7 yeşil). 2026-12-13: manuel koşum yapıldı (7/7 yeşil;
  snapshot 2026-12-12: 17.375 kayıt); aynı gün ikinci koşum yapılmaz.

### 4.2 Taşıma ve zaman aşımı
- E1/E6 dışındaki testler E1'in paylaşımlı yanıtını kullanır; istek sayısı koşum başına 2'dir (gövdeli + gövdesiz).
- Gövdesiz GET: Playwright `request` + `baseURL`; gövdesiz GET 400 beklenir.
- Gövdeli GET: `node:https`, `Content-Length: 2`, `{}` gövdesi; istek zaman aşımı 120 sn, test zaman aşımı 180 sn.
- Beklenen gövde ~16 MB; 32 MB üstü başarısızlıktır. Yanıt bellekte tutulur, diske yazılmaz.

### 4.3 CI job'u
- `.github/workflows/ci.yml` içinde ayrı **`playwright-epdk`** job'u (veya ayrı workflow):
  - `workflow_dispatch` + cron `30 3 * * *` UTC (mevcut `ui` cron'uyla çakışmadan).
  - `working-directory: playwright`, `npm ci`, `EPDK_CONTRACT_RUN=1 npx playwright test --project=epdk`.
  - Artefakt: `playwright/test-results`, varsa `playwright-report`, `Docs/EPDK-schema-snapshot.md`.
  - Secret gerekmez; yüzey public ve oturumsuz.
- CI çıkış IP'sinin kota davranışı `[doğrulanmadı]`; 429 gelirse job "yeşil" sayılmaz, uyarı üretir.

### 4.4 Elle koşum
```bash
cd playwright
EPDK_CONTRACT_RUN=1 npx playwright test --project=epdk
```
Çıktılar: `Docs/EPDK-schema-snapshot.md` (E2b), `playwright/test-results/`, konsol özeti.

## 5. Riskler ve bilinmeyenler

- **[takip]** Şema snapshot'ı 2026-12-12'de yenilendi (17.375 kayıt, alanlar aynı); E2 hâlâ regex ile gevşek doğruluyor — kesin alan adlarına geçiş bekliyor.
- **[kapsam dışı]** `lisans.epdk.gov.tr` UI'si reCAPTCHA v2 nedeniyle otomatik test edilmiyor; captcha aşılmaya çalışılmaz (bot tespiti + etik sınır).
- **[kota]** EPDK yüzeyi `playwright-surface-discover` probe'uyla yoklanmaz; keşif yalnız sözleşme testinin kendi koşumuyla yapılır (saatlik kota).
- **[onay gerekli]** EPDK kota politikası: CI ve iOS uygulaması aynı kota havuzunu paylaşır mı?
- **[doğrulanmadı]** GitHub Actions çıkış IP'sinin 429/rate-limit davranışı; CI'da yeşil koşum garanti değil.
- **[doğrulanmadı]** 16 MB gövde + 180 sn timeout'un CI kaynak maliyeti.
- **Şema drift'i:** EPDK alan adı değişirse E2 ve iOS `EPDKCatalogTests` birlikte kırılır; snapshot diff'i erken sinyal verir.
- **Snapshot commit edilmezse** plan tamamlanmaz; E2 kesinleştirmesi yapılamaz.
- **429 skip'i yeşil saymak** yanlış güven verir; başarı ölçütü ayrıca kontrol eder.

## 6. Başarı ölçütü

"Plan tamamlandı" denmesi için **hepsi** sağlanır:

1. E1 **200** döndü (skip değil) ve E2–E5 assertion'ları geçti; E6 **400** doğrulandı.
2. `Docs/EPDK-schema-snapshot.md` üretildi, yalnız alan adları içeriyor ve commit edildi; E2 kesin alan adlarına geçirildi (takip PR'ı).
3. CI'da `playwright-epdk` job'u tanımlı ve en az bir kez çalıştı; artefaktlar yüklendi.
4. 429 görüldüyse zaman + `Retry-After` koşum kaydına yazıldı; otomatik retry yapılmadı.
5. `Docs/Playwright-kapsam.md` tarih ve sonuçla güncellendi.

**Durum (2026-12-13):** 1 ✔ (7/7 yeşil) · 2 ◐ (snapshot 2026-12-12: 17.375 kayıt; E2 kesinleştirme bekliyor) · 3 ✖ (CI job henüz yok) · 4 — (429 görülmedi) · 5 ✔ (kapsam 2026-12-13'te güncellendi).

**Kapsam dışı istisna:** E7 kodlanmaz (aktif 429 tetikleme kotayı yakar); yalnız gözlem kaydı tutulur.
