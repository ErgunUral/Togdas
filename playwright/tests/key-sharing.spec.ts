/**
 * Togg KeySharing — web UX durumları (Docs/Playwright-KeySharing-plan.md rev. 3: K1–K6, K5b, K8, K10)
 *
 * Kural: yalnız dummy parametre kullanılır (repo Tests/KeySharingTests.swift sabitleri).
 * Gerçek VIN/token/kimlik malzemesi bu spec'te GEÇMEZ.
 * K7 (geçerli link UX'i) saha doğrulamasıdır — burada kodlanmaz.
 */
import { test, expect, type APIRequestContext } from '@playwright/test';

/** Repo testlerinden alınmış dummy paylaşım parametreleri — gerçek veri değildir. */
const DUMMY = '?seId=AQIDBAUG&no=BwgJCgsM';
const DUMMY_SHORT = '?seId=AQID&no=BwgJCgsM';

/**
 * iOS `KeySharingInvitation.parse` izin listesindeki diğer alan adları
 * (Core/KeySharing.swift `isAllowedHost`: togg.cloud, togg.com.tr, trumore.com.tr).
 * Bunlar KeySharing linki ÜRETMİYOR görünüyor (keşif 2026-12-13) — K8.
 */
const OTHER_ALLOWED_HOSTS = ['https://togg.com.tr', 'https://trumore.com.tr'];

type Outcome = 'content' | 'soft404' | 'rejected' | 'unreachable';

/**
 * K10: sonuç sınıflandırması. 2xx tek başına "içerik sunuldu" DEĞİLDİR:
 * <title> "Not Found" ise ya da gövde aynı host'taki rastgele (var olmayan)
 * yolun gövdesiyle birebir aynıysa sonuç "soft404" (sahte 200) sayılır.
 */
async function classify(request: APIRequestContext, url: string): Promise<Outcome> {
  const response = await request.get(url).catch(() => null);
  if (response === null) return 'unreachable';
  const status = response.status();
  if (status >= 300) return 'rejected';
  const body = await response.text();
  if (/<title>\s*not found/i.test(body)) return 'soft404';
  const origin = new URL(response.url()).origin;
  const probe = await request.get(`${origin}/bu-yol-yok-${Date.now().toString(36)}`).catch(() => null);
  if (probe && probe.status() < 300 && (await probe.text()) === body) return 'soft404';
  return 'content';
}

test.describe('Togg KeySharing — web UX durumları', () => {
  /**
   * K1 (keşifte kanıtlandı): geçersiz seId → 4xx + boş render.
   * Beklenen UX: kullanıcıya içerik gösterilmez; sunucu çökmez (5xx yok).
   */
  test('K1: geçersiz seId ile link açıldığında içerik sunulmaz ve sunucu çökmez', async ({ page }) => {
    let navigated = false;
    try {
      const response = await page.goto(`/KeySharing${DUMMY_SHORT}`);
      navigated = true;
      // Render edilebildiyse bile 4xx olmalı; 5xx = sunucu çökmesi = test hatası
      expect(response!.status(), 'hata durumu 4xx olmalı (5xx yok)').toBeGreaterThanOrEqual(400);
      expect(response!.status()).toBeLessThan(500);
    } catch (error) {
      // Keşifte gözlenen UX durumu: ERR_HTTP_RESPONSE_CODE_FAILURE (boş render)
      expect(navigated, 'ya 4xx ile navigasyon tamamlanmalı ya da bilinen boş-render hatası gelmeli').toBe(false);
      expect(String(error), 'bilinen net hatası bekleniyor').toContain('ERR_HTTP_RESPONSE_CODE_FAILURE');
    }
  });

  /** K2 (testli): mükerrer seId → iOS parite ile 4xx beklenir. */
  test('K2: mükerrer seId parametresi reddedilir (iOS parite)', async ({ request }) => {
    const response = await request.get(`/KeySharing${DUMMY}&seId=AQIDBAUG`);
    expect(response.status(), 'mükerrer seId 4xx dönmeli (sunucu iOS paritesini uygular)').toBeGreaterThanOrEqual(400);
    expect(response.status()).toBeLessThan(500);
  });

  /** K3 (testli): fragment → yoksayılır ya da 4xx; 5xx ve route karışıklığı olmamalı. */
  test('K3: fragment içeren link kabul ya da reddedilir ama sunucu çökmez', async ({ request }) => {
    const response = await request.get(`/KeySharing${DUMMY}#fragment`);
    const status = response.status();
    expect(status, 'fragment 2xx (yoksayılmış) ya da 4xx olabilir; 5xx yasak').toBeLessThan(500);
  });

  /** K4 (testli): userinfo@ URL → reddedilir; 5xx yasak. */
  test('K4: userinfo içeren URL sunulmaz', async ({ request }) => {
    const response = await request.get(`https://user@share.togg.cloud/KeySharing${DUMMY}`);
    expect(response.status()).toBeGreaterThanOrEqual(400);
    expect(response.status()).toBeLessThan(500);
  });

  /** K5: sahte host ve TLS düşürme — iOS KeySharingTests paritesi. */
  test('K5: sahte host bağlantı kurulamaz ya da reddedilir', async ({ request }) => {
    // DNS çözülmezse request hata fırlatır → bu da geçerli reddetme UX'idir
    const response = await request
      .get(`https://togg.cloud.evil.example/KeySharing${DUMMY}`)
      .catch((error) => {
        test.expect(String(error).length).toBeGreaterThan(0);
        return null;
      });
    if (response !== null) {
      expect(response.status(), 'sahte host 200 İÇERİK döndürmemeli').not.toBe(200);
    }
  });

  test('K5b: TLS düşürülmemeli — http istek https yönlendirilmeli', async ({ request }) => {
    const response = await request.get(`http://share.togg.cloud/KeySharing${DUMMY}`);
    const finalUrl = response.url();
    const status = response.status();
    // Ya 3xx/4xx ile reddedilir ya da https'e yükseltilir; http içerik sunulmamalıdır
    const upgraded = new URL(finalUrl).protocol === 'https:';
    const rejected = status >= 300;
    expect(upgraded || rejected, 'http içerik sunulmamalı: https yükseltme ya da 3xx/4xx reddi').toBe(true);
  });

  /** K6: yanlış yol → 4xx; doğru yol yalnız /KeySharing. */
  test('K6: /notKeySharing yolu reddedilir', async ({ request }) => {
    const response = await request.get(`/notKeySharing${DUMMY}`);
    expect(response.status()).toBeGreaterThanOrEqual(400);
    expect(response.status()).toBeLessThan(500);
  });

  /**
   * K8: iOS'un kabul ettiği diğer alan adlarında KeySharing içeriği sunulmaz.
   * Keşif 2026-12-13: togg.com.tr → 200 + "Not Found" (sahte 200);
   * trumore.com.tr → 301 www → 404. Host başına en çok 2 istek (sınıflandırma probu).
   */
  for (const host of OTHER_ALLOWED_HOSTS) {
    test(`K8: ${new URL(host).hostname} KeySharing içeriği sunmaz`, async ({ request }) => {
      const outcome = await classify(request, `${host}/KeySharing${DUMMY}`);
      test.info().annotations.push({ type: 'sonuç', description: outcome });
      expect(outcome, `${host}/KeySharing KeySharing içeriği sunmamalı (sonuç: ${outcome})`).not.toBe('content');
    });
  }

  /**
   * K10: sahte 200 ayrı sonuç sınıfıdır — sınıflandırıcının kendisi doğrulanır.
   * togg.com.tr var olmayan yolda 200 + "Not Found" döndürüyor (keşif 2026-12-13);
   * bu "içerik" sayılırsa K8 yanlış yeşil/kırmızı üretir.
   */
  test('K10: sahte 200 "içerik sunuldu" sayılmaz', async ({ request }) => {
    const outcome = await classify(request, `https://togg.com.tr/bu-yol-yok-k10-${Date.now().toString(36)}`);
    test.info().annotations.push({ type: 'sonuç', description: outcome });
    expect(['soft404', 'rejected'], `var olmayan yol içerik sayılmamalı (sonuç: ${outcome})`).toContain(outcome);
  });
});
