# Keşif raporu

**Tarih:** 25.11.2026

## Özet

| Metrik | Değer |
|---|---:|
| Analiz edilen mevcut özellik | 64 |
| Araştırılan rakip uygulama | 18 (internet erişimi yok, [RESEARCH-REQUIRED]) |
| İncelenen araştırma kaynağı | 0 (internet erişimi yok) |
| Keşfedilen yeni özellik | 58 |
| Daha önce önerilmiş özellik | 8 (EPIC-DIS-01) |
| Benzersiz yeni özellik | 50 |
| Kategori bazlı özellik dağılımı | 12 kategori |

## Kategori bazlı özellik dağılımı

| Kategori | Özellik sayısı |
|---|---:|
| Araç yönetimi | 5 |
| Apple Watch | 10 |
| Batarya ve şarj | 5 |
| Konum ve seyahat | 5 |
| Apple ekosistemi | 7 |
| Akıllı bildirimler | 5 |
| Yapay zekâ | 6 |
| Kullanıcı deneyimi | 6 |
| Güvenlik ve gizlilik | 4 |
| Analitik ve raporlama | 5 |
| Cihaz içi tanı | 2 |
| Yakınlık iyileştirme | 3 |
| **Toplam** | **58** |

## Platform bazlı özellik dağılımı

| Platform | Sayı |
|---|---:|
| iOS | 48 |
| watchOS | 10 |
| iOS + watchOS | 0 |
| Widget | 0 |
| Live Activity | 2 |
| App Intents | 1 |
| Apple Ecosystem | 7 |

## Yapay zekâ özellikleri

| ID | Özellik | Değer |
|---|---|---|
| NF-33 | Kullanım alışkanlıkları analizi | Orta |
| NF-34 | Enerji tüketimi tahmini | Düşük |
| NF-35 | Anomali tespiti | Düşük |
| NF-36 | Akıllı hatırlatıcılar | Düşük |
| NF-37 | Doğal dil bilgi sorgulama | Düşük |
| NF-38 | Araç kullanım özeti | Düşük |

## Yeni API gerektirmeyen özellikler

20 özellik (api-independent-features.md'de listelenen).

## Quick Wins

10 özellik (quick-wins.md'de listelenen).

## Teknik olarak uygulanabilir özellikler

20+ özellik READY durumunda.

## PoC gerektiren özellikler

- Live Activity (FD-LA-01)
- Sürüş odağında yakınlığı duraklatma (FD-FOCUS-01)
- StandBy widget
- Control Center Controls
- Spotlight entegrasyonu

## Engellenen özellikler

- Arka planda kapı komutu (REJ-BG-01)
- Android ProximityService taşıma (REJ-FGS-01)
- Komut kuyruğu ve retry (REJ-QUEUE-01)
- LLM ile komut (REJ-LLM-01)
- Widget/complication komutu (REJ-WIDGET-01)
- CarPlay (REJ-CAR-01)
- Çevrimdışı komut kuyruğu (REJ-OFFLINE-01)

## Güvenlik riskleri

- Tanı özetinde PII sızıntısı (R-SEC-01)
- Live Activity'de PII gösterimi (R-SEC-02)
- Guard kalıcılığında yanlış kanıt (R-SEC-03)
- Biyometrik bypass (R-SEC-04)

## Açık kararlar

- KARAR-AÇIK-DIS-01: Live Activity hangi senaryoda kullanılacak?
- KARAR-AÇIK-DIS-02: Cihaz içi tanı özeti nerede gösterilecek?
- KARAR-AÇIK-DIS-03: Guard kalıcılığı için hangi depolama?

## En değerli 20 yeni özellik

feature-scoring.md'de listelenen ilk 20 özellik.

## İlk geliştirilmesi önerilen 10 özellik

feature-scoring.md'de listelenen ilk 10 özellik.

## Önerilen ürün yol haritası

product-roadmap.md'de tanımlanan aşamalar.

## Oluşturulan dosyalar

### specs/discovery/
- current-feature-inventory.md
- market-research.md
- competitor-analysis.md
- competitor-feature-matrix.md
- apple-ecosystem-research.md
- user-feedback-analysis.md
- feature-gap-analysis.md
- new-feature-discovery.md
- innovative-features.md
- ai-feature-discovery.md
- watchos-feature-discovery.md
- api-independent-features.md
- feature-scoring.md
- feature-prioritization.md
- quick-wins.md
- top-20-features.md
- technical-feasibility.md
- security-risk-analysis.md
- research-sources.md
- discovery-report.md
- architecture-handoff.md

### Güncellenen dosyalar
- specs/feature-plan.md (Bölüm 18)
- specs/screen-map.md
- specs/traceability.md
- specs/test-strategy.md (docs/testing/)
- specs/decision-log.md

## Doğrulanmamış bulgular

İnternet erişimi bulunmadığından:
- Rakip uygulama özellikleri doğrulanamamıştır.
- App Store yorumları araştırılamamıştır.
- Kullanıcı toplulukları incelenememiştir.
- Apple platform yetenekleri resmi dokümantasyondan doğrulanamamıştır.

Tüm doğrulanamayan bulgular [RESEARCH-REQUIRED] olarak işaretlenmiştir.