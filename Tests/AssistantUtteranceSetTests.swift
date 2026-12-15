import XCTest
@testable import ToqdasCore

/// Asistan yönlendirme ölçümü: gerçek Türkçe cümleler ve beklenen yönlendirmeler.
/// Test, doğruluk oranını ve hatalı cümleleri raporlar. Eşik, mevcut başarıya göre
/// ayarlanır; ölçüm düşerse değişiklik regresyon sayılır.
final class AssistantUtteranceSetTests: XCTestCase {
    private struct Case {
        let text: String
        let expected: AssistantRoute
    }

    private let cases: [Case] = [
        // Durum sorguları
        Case(text: "arabanın şarjı kaç", expected: .query(.status(.battery))),
        Case(text: "pil yüzde kaç", expected: .query(.status(.battery))),
        Case(text: "menzil ne kadar", expected: .query(.status(.range))),
        Case(text: "kaç kilometre gidebilirim", expected: .query(.status(.range))),
        Case(text: "kapılar kilitli mi", expected: .query(.status(.locks))),
        Case(text: "kilit açık mı", expected: .query(.status(.locks))),
        Case(text: "bagaj açık mı", expected: .query(.status(.trunk))),
        Case(text: "camlar açık mı", expected: .query(.status(.windows))),
        Case(text: "klima açık mı", expected: .query(.status(.climate))),
        Case(text: "şarj durumu nedir", expected: .query(.status(.charging))),
        Case(text: "lastik basınçları", expected: .query(.status(.tirePressure))),
        Case(text: "dış sıcaklık kaç derece", expected: .query(.status(.outsideTemperature))),
        Case(text: "kaç kilometre yaptı", expected: .query(.status(.odometer))),
        Case(text: "12 V akünün şarjı kaç", expected: .query(.status(.auxiliaryBattery))),
        Case(text: "akü kaç yüzde", expected: .query(.status(.auxiliaryBattery))),
        // Komutlar (onay kapısı gerektirir)
        Case(text: "arabayı kilitle", expected: .action(.lock)),
        Case(text: "kapıları kapat lütfen", expected: .action(.lock)),
        Case(text: "kapıyı aç", expected: .action(.unlock)),
        Case(text: "bagajı aç", expected: .action(.trunk(open: true))),
        Case(text: "bagajı kapat", expected: .action(.trunk(open: false))),
        Case(text: "bagajı açar mısın", expected: .action(.trunk(open: true))),
        // Belirsiz / çoklu eylem
        Case(text: "kilidi açıp bagajı da aç", expected: .clarify(reason: .multipleActions)),
        Case(text: "arabayı kilitle ve klimayı aç", expected: .clarify(reason: .multipleActions)),
        Case(text: "bugün hava nasıl", expected: .clarify(reason: .unknown)),
        Case(text: "Ankara'ya gidebilir miyim", expected: .clarify(reason: .unknown)),
        // Yardım
        Case(text: "yardım", expected: .query(.help)),
        // Ek ifade çeşitliliği (konuşma dili, kısa ve dolaylı biçimler)
        Case(text: "şarjım ne kadar", expected: .query(.status(.battery))),
        Case(text: "bataryam kaç yüzde", expected: .query(.status(.battery))),
        Case(text: "kaç km yol gidebilirim", expected: .query(.status(.range))),
        Case(text: "menzilim ne kadar", expected: .query(.status(.range))),
        Case(text: "kapılar açık mı", expected: .query(.status(.locks))),
        Case(text: "araba kilitli mi", expected: .query(.status(.locks))),
        Case(text: "bagaj kapalı mı", expected: .query(.status(.trunk))),
        Case(text: "klima çalışıyor mu", expected: .query(.status(.climate))),
        Case(text: "klima kapalı mı", expected: .query(.status(.climate))),
        Case(text: "şarj oluyor mu", expected: .query(.status(.charging))),
        Case(text: "lastiklerim nasıl", expected: .query(.status(.tirePressure))),
        Case(text: "hava kaç derece", expected: .query(.status(.outsideTemperature))),
        Case(text: "dışarısı kaç derece", expected: .query(.status(.outsideTemperature))),
        Case(text: "toplam kaç kilometre", expected: .query(.status(.odometer))),
        Case(text: "odometre kaç", expected: .query(.status(.odometer))),
        Case(text: "akü durumu nasıl", expected: .query(.status(.auxiliaryBattery))),
        Case(text: "12 volt akü kaç", expected: .query(.status(.auxiliaryBattery))),
        Case(text: "camlar kapalı mı", expected: .query(.status(.windows))),
        Case(text: "kilidi aç", expected: .action(.unlock)),
        Case(text: "arabayı aç", expected: .action(.unlock)),
        Case(text: "kapıları kilitle", expected: .action(.lock)),
        Case(text: "arabayı kilitle lütfen", expected: .action(.lock)),
        Case(text: "bagajı açın", expected: .action(.trunk(open: true))),
        Case(text: "camları aç", expected: .action(.windows(open: true))),
        Case(text: "camları kapat", expected: .action(.windows(open: false))),
        Case(text: "klimayı aç", expected: .action(.climate(on: true, temperature: nil))),
        Case(text: "klimayı kapat", expected: .action(.climate(on: false, temperature: nil))),
        Case(text: "klimayı yirmi iki dereceye ayarla", expected: .action(.climate(on: true, temperature: 22))),
        Case(text: "pil durumu", expected: .query(.status(.battery))),
        Case(text: "menzil", expected: .query(.status(.range))),
        Case(text: "kilit durumu", expected: .query(.status(.locks))),
        Case(text: "bagaj durumu", expected: .query(.status(.trunk))),
        Case(text: "lastik basıncı", expected: .query(.status(.tirePressure))),
        Case(text: "kaç yüzde şarjım var", expected: .query(.status(.battery))),
        Case(text: "arabanın durumu nasıl", expected: .clarify(reason: .unknown)),
        Case(text: "selam", expected: .clarify(reason: .unknown)),
        Case(text: "teşekkürler", expected: .clarify(reason: .unknown)),
        Case(text: "hava durumu nasıl olacak", expected: .clarify(reason: .unknown)),
        Case(text: "en yakın şarj istasyonu nerede", expected: .query(.nearbyStations)),
        Case(text: "kilidi açıp klimayı aç", expected: .clarify(reason: .multipleActions)),
        Case(text: "bagajı aç camları kapat", expected: .clarify(reason: .multipleActions)),
        Case(text: "şarj durumu ve menzil", expected: .clarify(reason: .unknown)),
    ]

    func testRoutingAccuracyOnTurkishSet() {
        let router = AssistantRouter()
        var failures: [String] = []
        for c in cases {
            let got = router.route(c.text)
            if got != c.expected {
                failures.append("«\(c.text)» → \(got), beklenen \(c.expected)")
            }
        }
        let accuracy = Double(cases.count - failures.count) / Double(cases.count)
        print("[UtteranceSet] doğruluk \(Int(accuracy * 100))% (\(cases.count - failures.count)/\(cases.count))")
        for f in failures { print("[UtteranceSet] HATA: \(f)") }
        XCTAssertGreaterThanOrEqual(accuracy, 0.9, "Yönlendirme doğruluğu eşiğin altında")
    }
}
