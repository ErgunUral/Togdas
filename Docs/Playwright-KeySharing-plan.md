# Togg KeySharing — Web UX Durumları Playwright Test Planı — 2026-12-13 (rev. 3)

> **Rev. 3 (2026-12-13):** Yeniden koşum 7/7 passed (2,6 sn, 2026-12-13). Tablo kapsam raporuyla hizalandı
> (K2–K5b "plan" değil **testli**). Yeni kapsam: iOS'un kabul ettiği diğer alan adları (K8–K10) —
> keşifte `togg.com.tr` her yola **sahte 200** ("Not Found" başlıklı) döndüğü görüldü.

> **Rev. 2 (2026-12-05):** K1–K6 testleri 7/7 passed (4,2 sn, 2026-12-05). K7 (geçerli link UX'i) saha doğrulaması, Playwright dışı.
> **Rev. 1 (2026-11-12):** Orijinal plan; K2–K5 "[doğrulanmadı]" olarak işaretlendi.
> Uygulama: `playwright/tests/key-sharing.spec.ts` · Kapsam: `Docs/Playwright-kapsam.md`.

## 1. Amaç ve kapsam

**Amaç:** `share.togg.cloud/KeySharing` BLE dijital anahtar paylaşım linkinin **web UX durumlarını**
Playwright ile doğrulamak. Rev. 3 ile, iOS `KeySharingInvitation.parse`'ın kabul ettiği diğer alan
adlarının (`togg.com.tr`, `trumore.com.tr` ve alt alanları — `Core/KeySharing.swift` `isAllowedHost`)
tarayıcıda KeySharing içeriği **sunmadığı** da doğrulanır.

**Kapsam dışı (bilinçli):**
- EPDK şarj istasyonu hattı — canlı keşifte doğrulandı: `apigateway.epdk.gov.tr` UI'siz API yüzeyi
  (GET → 400, kök → 404, portal yok). UX/UI yalnızca iOS tarafında; Playwright web planı üretilmedi.
- Geçerli (canlı) paylaşım linki üretimi — gerçek cihaz oturumu gerektirir, saha doğrulamasıdır.
- iOS native UI metinleri (`Araç durumu`, `12 V` vb.) — web'e bakan yüzeyde değildir.

## 2. Kritik yol senaryoları

| # | Senaryo (tek cümle) | Beklenen sonuç | Durum |
|---|---|---|---|
| K1 | Geçersiz `seId` (kısa/base64 dışı) içeren link tarayıcıda açılır | 4xx; render edilebilir bir hata sayfası ya da hatasız boş yanıt; çökme/5xx yok | **testli** (commit e8b1c56, 2026-12-05) |
| K2 | Mükerrer `seId` parametresi (`seId=A&seId=A&no=B`) | 4xx; iOS URL doğrulayıcıyla aynı reddetme mantığı | **testli** (2026-12-05, yeniden 2026-12-13) |
| K3 | Link sonunda `#fragment` olduğunda | Fragment yoksayılır ya da 4xx; 5xx yok (iOS ise fragment'lı URL'yi reddeder) | **testli** (2026-12-05, 2026-12-13) |
| K4 | `userinfo@` içeren URL (`https://user@share.togg.cloud/...`) | 4xx / reddetme; iOS parite ile tutarlılık | **testli** (2026-12-05, 2026-12-13) |
| K5 | Sahte host (`togg.cloud.evil.example`) | Bağlantı kurulamaz ya da 4xx; iOS KeySharingTests paritesi | **testli** (2026-12-05, 2026-12-13) |
| K5b | TLS düşürme (`http://share.togg.cloud/...`) | http istek https yönlendirilmeli veya 3xx/4xx reddedilir; http içerik sunulmamalı | **testli** (2026-12-05, 2026-12-13) |
| K6 | Yanlış yol (`/notKeySharing`) | 4xx; doğru yol yalnız `/KeySharing` | **testli** (2026-12-05, 2026-12-13) |
| K7 | Geçerli link (gerçek cihaz oturumundan) açıldığında paylaşım/onay UX'i render edilir | Sayfa görünür, token/seId değeri DOM/log/ekran görüntüsünde **geçmez** | **saha doğrulaması** — Playwright dışı; `Docs/Playwright-K7-saha-test-kaydi.md` şablonu var, doldurulmadı |
| K8 | iOS'un kabul ettiği diğer alan adlarında link tarayıcıda açılır: `togg.com.tr/KeySharing?…`, `trumore.com.tr/KeySharing?…` | KeySharing içeriği sunulmaz. Keşif 2026-12-13: `togg.com.tr` → **200 + `<title>Not Found`** (her yolda aynı 47 KB sayfa); `trumore.com.tr` → 301 `www.trumore.com.tr` → 404; `share.trumore.com.tr`, `share.togg.com.tr` → DNS yok | **testli** (2026-12-13; togg.com.tr = soft404, trumore.com.tr = rejected) |
| K9 | iOS izin listesi ↔ gerçek link üreten alan adları | Trumore davetinin gerçek host'u K7 saha kaydında not edilir; iOS listesi bundan geniş mi karar verilir **[onay gerekli: izin listesi daraltılsın mı]** | plan — saha kaydına bağlı |
| K10 | Sahte 200 tespiti (K1–K8 genelinde) | Durum kodu 2xx olsa bile `<title>` "Not Found" ya da gövde, her yolda aynı sayfa ise "içerik sunuldu" **denmez**; sonuç "içerik yok (sahte 200)" olarak raporlanır | **testli** (2026-12-13; `classify()`; negatif kontrol: togg.com.tr ana sayfası "content" sınıflanır) |

## 3. Veri kuralları (Invariants)

- Test malzemesi **sadece dummy** değerler: `seId=AQIDBAUG&no=BwgJCgsM` (ve `seId=AQID&no=BwgJCgsM`).
  Gerçek VIN, token, cihaz kimliği **kullanılmaz**; test çıktısı, isimler, ekran görüntüsü adları da aynı kurala tabi.
- Sahte 200 (soft-404) **hata değil, ayrı bir sonuç sınıfıdır**: "içerik yok (sahte 200)"; ne "geçti/içerik var" ne
  "5xx" sayılır. Karşılaştırma için aynı host'ta rastgele bir yol (`/bu-yol-yok-<rastgele>`) referans alınır.
- Konum senaryoları planlanmadı — telefon konumu hiçbir yüzeyle paylaşılmaz (iOS invariant).
- Eksik/boş yanıt `0`'a çevrilmez; hata kodu + boş render ayrı bir UX durumu olarak kaydedilir (K1'de kanıtlandı).

## 4. Ortam ve önkoşullar

- Yüzey: `https://share.togg.cloud/KeySharing` — **oturumsuz, public** (negatif durumlar için).
- K8/K10 ek yüzeyleri: `https://togg.com.tr`, `https://trumore.com.tr` (public kurumsal siteler; yalnız dummy
  parametreli tek GET, koşu başına host başına en çok 2 istek).
- Araç: Playwright (TypeScript, `browser_navigate` + HTTP status + snapshot DOM kontrolü).
- storageState gerekmez — KeySharing linki cihaz kimliğiyle değil, link içindeki parametrelerle taşınır [doğrulanmadı — canlı link akışı saha testinde teyit edilmeli].
- Koşu frekansı düşük tutulur (bilinmeyen rate-limit'e karşı; EPDK'da 429 kota dersi alınmıştır).

## 5. Riskler ve bilinmeyenler

- K2–K5b sunucu davranışı testli; iOS paritesi (fragment/userinfo iOS'ta kesin red) sunucuda "5xx yok" düzeyinde
  doğrulanır, birebir aynı ret mantığı **[doğrulanmadı]**.
- **[onay gerekli]** iOS izin listesi (`togg.cloud`, `togg.com.tr`, `trumore.com.tr` + alt alanlar) bugün link
  üretmediği görülen alan adlarını da kapsıyor. Link yalnız `seId`/`no` taşıdığı ve imza sunucuda doğrulandığı için
  doğrudan risk düşük; ancak sahte bir alt alan (`x.togg.com.tr`) linki uygulamada "geçerli davet" gibi görünebilir.
  Daraltma kararı K9 saha kaydından sonra verilir.
- **[doğrulanmadı]** `togg.com.tr`'nin sahte 200 davranışı kalıcı mı (CDN/SPA yapılandırması değişebilir).
- **[onay gerekli]** Sunucunun (share.togg.cloud) negatif durumlar için HTML hata sayfası mı yoksa salt HTTP
  status mu döndüğü — keşifte tarayıcı render yapmadı; UX hedefi (kullanıcıya anlamlı hata ekranı) için
  ürün tarafıyla konuşulmalı.
- **[doğrulanmadı]** Geçerli linkin ömrü, tek kullanımlık olup olmadığı, süresi dolan linkin UX'i (K7 alt senaryosu).
- **[onay gerekli]** Canlı link üretimi ve saha doğrulaması için ürün tarafı onayı gerektirilir.
- Sunucu tarafı davranış değişikliği iOS sözleşme sürümüyle (1.0.24.42 paritesi) senkron kontrol edilmeli —
  iOS `refresh` akışı `VehicleTelemetry(data:)` ayrımı bu yüzeye dokunmaz.

## 6. Başarı ölçütü

- K1–K6 + K5b senaryolarının tamamı Playwright'ta koşulur ve her biri **kök nedenli** sonuç raporlar (✔ 2026-12-13, 7/7).
- K8 ve K10 kodlanıp yeşil koşar; sahte 200 ayrı sonuç sınıfı olarak raporlanır.
- K9 için karar (izin listesi aynen / daralt) plana işlenir.
- K1 keşif bulgusu kanıt olarak plana işlenmiştir (4xx + boş render).
- K7 saha doğrulaması için ayrı test kaydı açılır; Playwright kapsamı bu maddeyi "saha" olarak raporlar.
- Hiçbir test çıktısında VIN/token/kimlik malzemesi geçmez (koşu log'u denetimiyle).

---

**Plan güncellemesi (2026-12-05):** K1–K6 testleri yürütüldü ve tamamlandı; K7 saha doğrulaması için kullanıcı/üye onayı bekleniyor. K2–K5 "[doğrulanmadı]" olarak kalıyor; K3–K5'in iOS paritesi sunucu tarafında da geçerli mi sorusu ürün tarafına aittir.

**Plan güncellemesi (2026-12-13, rev. 3):** K1–K6 + K5b yeniden koşuldu (7/7, 2,6 sn). K8–K10 eklendi: iOS'un kabul ettiği
diğer alan adlarının keşfi yapıldı (yukarıdaki K8 satırı); kodlama `playwright-test-generate` ile, onaydan sonra.
**Kodlama (2026-12-13):** K8 (iki host) + K10 `playwright/tests/key-sharing.spec.ts`'e eklendi; `classify()` sonuç
sınıfları content / soft404 / rejected / unreachable, test ek açıklamasında raporlanır. Koşum 10/10 passed (2,8 sn).

