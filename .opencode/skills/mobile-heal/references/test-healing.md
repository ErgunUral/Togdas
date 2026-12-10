# Test healing

## Başarısız test analizi

Başarısız bir test tespit edildiğinde:

1. **Testin amacını belirle** — Hangi kabul kriterini test ediyor?
2. **Test hatası vs uygulama hatası** — Hangisi?
3. **Tekrar üret** — Deterministik adımlar.
4. **Kök neden** — Neden başarısız?
5. **Düzeltme** — Uygulama veya test.
6. **Yeniden çalıştır** — İlgili testler.
7. **Regresyon** — Etkilenen testler.

## Test hatası vs uygulama hatası

| Durum | Neden | Çözüm |
|---|---|---|
| Test assertion yanlış | Test kodu hatalı | Test kodunu düzelt |
| Mock yanlış yapılandırılmış | Mock setup hatalı | Mock'u düzelt |
| Test izolasyonu bozuk | Paylaşılan state | State'i izole et |
| Uygulama hatası | Production kodu hatalı | Production kodunu düzelt |
| Flaky test | Zamanlama/bağımlılık | Deterministik hale getir |
| Environment farkı | Simulator vs cihaz | Environment kontrol et |

## Flaky test

### Nedenler
- Gerçek saat bağımlılığı
- Ağ isteği
- Rastgele veri
- Paylaşılan mutable state
- Race condition
- Zamanlama bağımlılığı

### Çözümler
- `Date` parametresi enjekte et
- Mock ağ katmanı
- Deterministik test verisi
- İzole state
- `waitForExistence` ile koşula bağlı bekleme
- `advanceUntilIdle` (Swift Testing)

### Flaky test tespiti
```bash
# 10 ardışık koşu
for i in {1..10}; do swift test --filter <TestName> --no-parallel; done
```

3+ kez başarısız → flaky.

## Yasaklar

- Başarısız testi silme.
- Başarısız testi devre dışı bırakma.
- Assertion değerini gerekçesiz değiştirme.
- Test kapsamını düşürme.
- Hataları try/catch ile gizleme.
- Timeout değerlerini gerekçesiz artırma.
- Gerçek uygulama hatasını mock ile gizleme.
- Güvenlik kontrollerini test amacıyla devre dışı bırakma.
- Çalıştırılmamış testleri başarılı olarak raporlama.

## Test healing kuralları

1. Testin amacını ve bağlı olduğu kabul kriterini belirle.
2. Test hatası ile uygulama hatasını ayır.
3. Hata tekrar üretilebiliyorsa kök nedenini belirle.
4. Uygulama hatası varsa production kodunu düzelt.
5. Test hatası varsa test kodunu düzelt.
6. Flaky testleri gerçek nedenlerine göre iyileştir.
7. Test verilerini ve ortam bağımlılıklarını kontrol et.
8. Gereksiz sabit bekleme sürelerini kaldır.
9. Asenkron testlerin deterministik çalışmasını sağla.
10. İlgili testleri yeniden çalıştır.
11. Etkilenen regresyon testlerini çalıştır.

## XCTest vs Swift Testing

### XCTest
```swift
final class MyTests: XCTestCase {
    func testX() async {
        let result = await fetch()
        XCTAssertEqual(result, expected)
    }
}
```

### Swift Testing
```swift
@Test("X testi")
func xTest() async {
    let result = await fetch()
    #expect(result == expected)
}
```

Mevcut XCTest testlerini gereksiz yere dönüştürme. Yeni testlerde proje uygunsa Swift Testing kullan.

## Test izolasyonu

| Kaynak | İzolasyon |
|---|---|
| UserDefaults | `UserDefaults(suiteName: UUID().uuidString)` |
| NotificationCenter | Özel `NotificationCenter()` instance |
| Date | `now: Date = Date()` parametresi |
| BLE/Network | Protocol tabanlı mock |
| FileManager | Geçici dizin (`FileManager.temporaryDirectory`) |

## Asenkron test

```swift
func testAsync() async {
    let expectation = XCTestExpectation(description: "fetch")
    Task {
        let result = await fetch()
        XCTAssertEqual(result, expected)
        expectation.fulfill()
    }
    await fulfillment(of: [expectation], timeout: 5)
}
```

Swift Testing'de:
```swift
@Test("Async test")
func asyncTest() async {
    let result = await fetch()
    #expect(result == expected)
}
```

## Test healing raporu

Her healing işlemi sonunda:

- Hangi testler başarısızdı
- Kök neden neydi
- Hangi kod değiştirildi
- Hangi testler yeniden çalıştırıldı
- Regresyon sonuçları
- Açık riskler