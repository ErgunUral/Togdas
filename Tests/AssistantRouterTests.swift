import XCTest
@testable import ToqdasCore

/// Toqq Asistan yönlendiricisi: sorgu/eylem/belirsiz ayrımı ve çoklu eylem koruması.
final class AssistantRouterTests: XCTestCase {
    private let router = AssistantRouter()

    func testQuestionWithLockWordIsNotCommand() {
        // Faz 0'da Foundation Models bunu lockCar olarak sınıflandırmıştı.
        // Soru bir durum sorgusudur; komuta (kilit açma) dönmemesi önemli.
        XCTAssertEqual(router.route("arabamın kilidi açık mı"), .query(.status(.locks)))
        XCTAssertEqual(router.route("kilit açık mı"), .query(.status(.locks)))
    }

    func testStatusIsQuery() {
        XCTAssertEqual(router.route("arabanın şarjı kaç"), .query(.status(.battery)))
    }

    func testImperativesAreActions() {
        XCTAssertEqual(router.route("arabayı kilitle"), .action(.lock))
        XCTAssertEqual(router.route("kapıyı aç"), .action(.unlock))
        XCTAssertEqual(router.route("bagajı açar mısın"), .action(.trunk(open: true)))
    }

    func testMultipleActionsAreClarified() {
        XCTAssertEqual(router.route("kilidi açıp bagajı da aç"), .clarify(reason: .multipleActions))
        XCTAssertEqual(router.route("arabayı kilitle ve klimayı aç"), .clarify(reason: .multipleActions))
    }

    func testOutOfScopeIsClarified() {
        XCTAssertEqual(router.route("bugün hava nasıl"), .clarify(reason: .unknown))
        XCTAssertEqual(router.route("Ankara'ya gidebilir miyim"), .clarify(reason: .unknown))
    }
}

final class AssistantAuxBatteryRoutingTests: XCTestCase {
    func testTwelveVoltBatteryQuestionsAreAuxiliaryStatus() {
        let router = AssistantRouter()
        XCTAssertEqual(router.route("12 V akünün şarjı kaç"), .query(.status(.auxiliaryBattery)))
        XCTAssertEqual(router.route("akü kaç yüzde"), .query(.status(.auxiliaryBattery)))
        XCTAssertEqual(router.route("12 volt akü ne durumda"), .query(.status(.auxiliaryBattery)))
    }

    func testVehicleBatteryStillBattery() {
        XCTAssertEqual(AssistantRouter().route("arabanın şarjı kaç"), .query(.status(.battery)))
    }
}
