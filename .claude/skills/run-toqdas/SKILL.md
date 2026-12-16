---
name: run-toqdas
description: Toqdas iOS uygulamasını derle, iPhone'a kur, aç ve dokunmadan sür — ekran görüntüsü al, kilit/bagaj efektinin oynadığını doğrula, Ayarlar sayfalarını aç, BLE tanı kaydını çek, birim ve Playwright web testlerini (KeySharing, EPDK) çalıştır. "run toqdas", "uygulamayı çalıştır", "telefona kur", "ekran görüntüsü al", "efekti test et", "ayarları kontrol et", "logları kontrol et", build/launch/screenshot/test istendiğinde kullan.
---

# Toqdas'ı çalıştır ve sür

Toqdas, gerçek iPhone'da (BLE dijital anahtar → simülatör işe yaramaz) çalışan
bir SwiftUI uygulaması. Mac'ten `xcrun devicectl` ile kurulur, açılır ve ekran
görüntüsü alınır; dokunma yoktur. Ekranlar **DEBUG açılış argümanlarıyla**
açılır, sonuç ekran görüntüsü kareleri karşılaştırılarak doğrulanır. Hepsi tek
sürücüde: `.claude/skills/run-toqdas/driver.py` (yollar repo köküne göredir;
çıktılar `.claude/skills/run-toqdas/out/`, git'e girmez).

## Ön koşullar
- macOS + Xcode 27, Python 3 + Pillow (`python3 -c "import PIL"`).
- iPhone 17 Pro Max USB/Wi-Fi ile eşli, Geliştirici Modu açık, telefon **açık ve kilitsiz**.
  Başka cihaz: `TOQDAS_DEVICE=<UDID>` ortam değişkeni.
- Ücretsiz Apple hesabı (takım `2QAL5894CY`): profil 7 günde dolar; bkz. Sorun giderme.

## Derle ve kur
```bash
python3 .claude/skills/run-toqdas/driver.py build          # iPhone, build17/
python3 .claude/skills/run-toqdas/driver.py install
python3 .claude/skills/run-toqdas/driver.py build watch    # saat (generic watchOS)
```

## Sür (ajan yolu)
```bash
# Kilit/bagaj efektini aç ve oynadığını doğrula (araca komut GİTMEZ):
python3 .claude/skills/run-toqdas/driver.py demo lock        # lock|unlock|trunkOpen|trunkClose
python3 .claude/skills/run-toqdas/driver.py demo trunkOpen
# Ayarlar kökü ya da alt sayfası (vehicle|automation|effects|charging|notifications|appearance|help):
python3 .claude/skills/run-toqdas/driver.py settings root
python3 .claude/skills/run-toqdas/driver.py settings vehicle
# Tek ekran görüntüsü (o anki ekran):
python3 .claude/skills/run-toqdas/driver.py ss check
# BLE tanı kaydının son olayları (2001 epoch düzeltmeli):
python3 .claude/skills/run-toqdas/driver.py diag --last 8
```
- `demo` çıktısı: `OYNADI [kareler]` (çıkış 0), `OYNAMADI` (2), `GEÇERSİZ` (3: ekran
  kapalı ya da test dışında değişti). Özet görsel `out/demo_<tür>_sheet.png` — **açıp bak**.
  Doğrulanmış örnek (2026-12-13): `lock: OYNADI [7, 8, 9, 10, 11, 12]` — farlar açık →
  "Ayna katlanıyor" yakın çekimi → kırmızı alt ışık → kırmızı kilit, farlar söner.
- `settings` son kareyi yazar (`out/settings_<sayfa>_10.png`); onu oku.
- `launch` alt komutu argümanları `--` ile iletir (demo/settings bunu kullanır).

## Test
```bash
python3 .claude/skills/run-toqdas/driver.py test     # swift test, 960 test (2026-12-17)
```

Web yüzeyleri (Playwright; `playwright/` altında, `npm` bağımlılıkları kurulu):
```bash
cd playwright && npx playwright test tests/key-sharing.spec.ts --reporter=list     # KeySharing, 10 test, ~3 sn
cd playwright && EPDK_CONTRACT_RUN=1 npx playwright test --project=epdk --trace on --reporter=list   # EPDK, 7 test
```
EPDK spec'i env olmadan **bilinçli olarak skip** eder (saatlik kota → günde en çok 1 koşum);
"7 skipped" kırık değildir. Planlar: `Docs/Playwright-*-plan.md`, kapsam `Docs/Playwright-kapsam.md`.

## İnsan yolu
Xcode'da `Toqdas` şemasını iPhone'a çalıştır. Dokunarak test gerekir (kalibrasyon,
yakınlık onayı, Fotoğraflar seçici) — sürücü bunları yapamaz; kullanıcıdan iste.

## Tuzaklar
- **Kullanıcı telefonu kullanıyorsa sonuç geçersizdir.** Bu oturumda kareler WhatsApp
  dönüşü, kaydırılmış pano, Uygulama Arşivi ve kapalı ekran (tamamen siyah) gösterdi;
  sürücü bunları `GEÇERSİZ` sayar. Tekrar etmeden önce kullanıcıya sor.
- Telefon kilitliyken `launch` ekranı uyandırır ama ilk kare **parola ekranıdır**; kilit
  açma geçişi büyük fark üretir. Sürücü ilk 3 kareyi efekt saymaz (önceden bu yüzden
  4 karelik koşu yanlış "OYNADI [2]" verdi).
- Efekt bölgesi kırpması (`60,1550,1260,2150`, 1320×2868 ekran) Araç sekmesi **en
  üstteyken** Araç görünümü kartına denk gelir; pano kaydırılmışsa yanlış yere bakar.
- `-lockEffectDemo` efekti **2,5 sn sonra** tetikler ve video 3–4 sn sürer; açılış süresi
  değişken olduğundan 15–16 kare (~10 sn) alınır. İlk 1–3 kare açılış ekranıdır.
- devicectl argümanları `--` olmadan verilirse `-lockEffectDemo` devicectl seçeneği sanılır.
- Kilit/bagaj efekti gerçekte aracın imzalı telemetrisindeki geçişle tetiklenir; demo
  yalnız önizlemedir. Gerçek akışı doğrulamak için araç başında kullanıcı gerekir.
- `ss` tamamen siyah bir kare dönerse telefon kilitli ya da ekran kapalıdır; bu bir sürücü hatası değil, sonuç geçersizdir. Kullanıcıdan kilidi açmasını iste ve yeniden al.
- Tanı plist'i uygulama ön plandayken bellekte toplanır; en güncel olaylar için uygulama
  arka plana alınmış olmalı. Zaman damgaları 2001 epoch'tur (+978307200).
- Yeni App dosyası pbxproj'a eklenirken adında `+` varsa `name`/`path` tırnaklı yazılmalı;
  yoksa `xcodebuild: Unable to read project` (plutil -lint yakalamaz).

## Sorun giderme
- `"Toqdas" artık ulaşılabilir değil` / kurulumda profil hatası → profil süresi doldu.
  `~/.toqdas/renew-signing.sh` (launchd `com.ergunural.toqdas.renew`) yeniler; log
  `~/Library/Logs/toqdas-renew.log`. İlk kurulumda telefonda geliştiriciye güven gerekebilir.
- `demo …: GEÇERSİZ — ekran kapalı/kilitli` → telefonu aç, uygulamayı Araç sekmesinde
  bırak, tekrar çalıştır.
- Saat derlemesi cihaz kimliğiyle başarısız (saat erişilemez) → `build watch` genel
  watchOS hedefini kullanır, bu yüzden geçer.
