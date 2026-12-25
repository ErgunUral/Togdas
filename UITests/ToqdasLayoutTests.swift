// Pano iskeleti: durum → öncelik → hızlı kontroller sırası, "Tüm kontroller"
// derinliği ve şarj hesaplayıcı. Yoğunluk tercihi `-uiTestResetLook` ile her
// testte sıfırlanır; test sonunda Rahat'a dönülür.

import XCTest

final class ToqdasLayoutTests: ToqdasUITestCase {
    /// Ana ekran sırası: hızlı kontroller, "Tüm kontroller" düğmesinden önce.
    /// (Ayrıntılı kartlar derinlikte; ilk ekran beş blokla sınırlı.)
    func testVehicleScreenPlacesQuickActionsAboveAllControls() {
        let app = launchFixture(["-uiTestResetLook"])
        let dashboard = DashboardScreen(app: app)
        dashboard.waitForLoad()
        dashboard.selectTab("Araç")

        let quickActions = app.staticTexts["Hızlı kontroller"]
        XCTAssertTrue(quickActions.waitForExistence(timeout: 5), "Hızlı kontroller yok")

        let controls = dashboard.allControls
        XCTAssertTrue(controls.waitForExistence(timeout: 5), "Tüm kontroller düğmesi yok")
        if !controls.isHittable { controls.scrollIntoView(app) }
        XCTAssertLessThan(quickActions.frame.minY, controls.frame.minY,
                          "Hızlı kontroller 'Tüm kontroller'den önce gelmeli")
    }

    /// Cam/güvenlik araç sekmesindeki derinlikte; yakınlık kartı ise
    /// mimaride taşındığı güncel yüzey olan Ayarlar → Dijital anahtar ve
    /// otomasyonda görünür.
    func testAllControlsRevealsSecurityAndProximitySections() {
        let app = launchFixture(["-uiTestResetLook", "-scrollCamControls"])
        let dashboard = DashboardScreen(app: app)
        dashboard.waitForLoad()
        dashboard.selectTab("Araç")

        let security = app.staticTexts["windows.security"]
        XCTAssertTrue(security.scrollIntoView(app),
                      "Cam ve güvenlik bölümü derinlikte yok")

        XCTAssertTrue(dashboard.allControls.waitForExistence(timeout: 5),
                      "Tüm kontroller düğmesi yok")
        for _ in 0..<3 where !dashboard.allControls.isHittable {
            app.swipeDown()
        }
        XCTAssertTrue(dashboard.allControls.isHittable,
                      "Tüm kontroller düğmesi ekran dışında kaldı")
        dashboard.allControls.tap()
        XCTAssertTrue(security.waitForNonExistence(timeout: 3),
                      "Tüm kontroller kapanınca cam/güvenlik gizlenmedi")

        dashboard.openMenu()
        let automation = app.buttons["settings.automation"]
        XCTAssertTrue(automation.waitForExistence(timeout: 5),
                      "Dijital anahtar ve otomasyon ayarı yok")
        automation.tap()
        XCTAssertTrue(dashboard.proximityScenarios.waitForExistence(timeout: 5),
                      "Yakınlık kartı ayarlar yüzeyinde yok")
    }

    func testChargingCalculatorUpdatesEnergyAndCost() {
        // `-scrollChargingCalculator` hesaplayıcıyı ekranın üstüne kaydırır;
        // böylece test kaydırma hareketleriyle kaydırıcılara dokunmaz.
        let app = launchFixture(["-openChargingTab", "-scrollChargingCalculator"])
        let dashboard = DashboardScreen(app: app)
        dashboard.waitForLoad()

        let target = app.sliders["calculator.targetPercent"]
        XCTAssertTrue(target.waitForExistence(timeout: 5), "Hedef doluluk kaydırıcısı yok")
        XCTAssertTrue(waitForHittable(target), "Hedef doluluk kaydırıcısına ulaşılamadı")

        let energy = app.staticTexts["calculator.energy"]
        let cost = app.staticTexts["calculator.cost"]
        XCTAssertTrue(energy.waitForExistence(timeout: 5), "Tahmini enerji yok")
        XCTAssertTrue(cost.exists, "Tahmini ücret yok")

        // Varsayılanlar (başlangıç %20, hedef %80) sıfırdan farklı bir tahmin üretmeli.
        let initialEnergy = energy.label
        XCTAssertNotEqual(initialEnergy, "0 kWh", "Varsayılan tahmin sıfır olmamalı")

        // Önce düşük bir hedefe çek, sonra %100'e çıkar.
        target.adjust(toNormalizedSliderPosition: 0.2)
        XCTAssertTrue(waitForLabelChange(energy, from: initialEnergy),
                      "Hedef doluluk değişince tahmini enerji değişmedi")
        let lowEnergy = energy.label
        let lowCost = cost.label

        target.adjust(toNormalizedSliderPosition: 1.0)
        XCTAssertTrue(waitForLabelChange(energy, from: lowEnergy),
                      "Hedef %100 olunca tahmini enerji değişmedi")
        XCTAssertTrue(waitForLabelChange(cost, from: lowCost),
                      "Hedef %100 olunca tahmini ücret değişmedi")
        if let low = kilowattHours(lowEnergy), let high = kilowattHours(energy.label) {
            XCTAssertGreaterThan(high, low, "Enerji hedefle birlikte artmalı")
        } else {
            XCTFail("Enerji değeri çözümlenemedi: \(lowEnergy) / \(energy.label)")
        }
    }

    func testChargingCalculatorStatesAssumptionsWithoutStartingCharge() {
        let app = launchFixture(["-openChargingTab", "-scrollChargingCalculator"])
        let dashboard = DashboardScreen(app: app)
        dashboard.waitForLoad()

        XCTAssertTrue(app.staticTexts["Şarj Hesaplama"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Kapasite ve fiyat varsayımdır"].exists)

        let note = app.staticTexts[
            "Kapasite ve fiyat varsayımdır; şarj kayıpları hesaba katılmaz. Araçta şarj başlatmaz."
        ]
        XCTAssertTrue(note.waitForExistence(timeout: 5), "Varsayım/şarj başlatmama notu yok")
    }

    private func waitForLabelChange(_ element: XCUIElement, from old: String,
                                    timeout: TimeInterval = 3) -> Bool {
        let predicate = NSPredicate(format: "label != %@", old)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    private func waitForHittable(_ element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let predicate = NSPredicate(format: "isHittable == true")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    /// "70,8 kWh" → 70.8
    private func kilowattHours(_ label: String) -> Double? {
        Double(label.replacingOccurrences(of: "kWh", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: "."))
    }
}
