// Görünüm tercihlerinin kalıcılığı ve oturum kapatma.
// `-uiTestResetLook` (yalnız DEBUG) tema/düzen anahtarlarını temizler;
// testler kendi başlangıç durumlarını garanti eder.

import XCTest

final class ToqdasSettingsTests: ToqdasUITestCase {
    /// Yeniden başlatır; `-uiTestResetLook` gönderilmez ki tercihler korunsun.
    private func relaunch(_ app: XCUIApplication) -> XCUIApplication {
        app.terminate()
        let relaunched = XCUIApplication()
        relaunched.launchArguments = ["-uiTestSignedOut", "-uiTestFixture"]
        relaunched.launch()
        DashboardScreen(app: relaunched).waitForLoad()
        return relaunched
    }

    func testThemeChoicePersistsAcrossRelaunch() {
        var app = launch(["-uiTestFixture", "-uiTestResetLook"])
        DashboardScreen(app: app).waitForLoad()

        DashboardScreen(app: app).openMenu().selectTheme("Yüksek Kontrast")

        app = relaunch(app)
        let menu = DashboardScreen(app: app).openMenu()
        XCTAssertTrue(menu.theme("Yüksek Kontrast").waitForExistence(timeout: 5))
        XCTAssertTrue(menu.theme("Yüksek Kontrast").isSelected,
                      "Tema seçimi yeniden başlatmada korunmadı")
        XCTAssertFalse(menu.theme("Kurumsal").isSelected)

        // Diğer testleri etkilememek için varsayılana dön.
        menu.selectTheme("Kurumsal")
    }

    /// Eski 4 "düzen" 2 gerçek tercihe indi: Rahat / Sıkı. Sıkı yoğunluk
    /// içeriği gizlemez; yalnız blok aralığını daraltır (bilgi kaybı yok).
    func testDensityChoicePersistsAcrossRelaunch() {
        var app = launch(["-uiTestFixture", "-uiTestResetLook"])
        var dashboard = DashboardScreen(app: app)
        dashboard.waitForLoad()

        dashboard.openMenu().selectLayout("Sıkı")

        // Görünüm sayfası ayrı bir navigation yüzeyi; seçimin ardından
        // panoya dönmeden alttaki öğeler ekran dışı hiyerarşide kalır.
        for _ in 0..<2 where !dashboard.menuButton.isHittable {
            let back = app.navigationBars.buttons.element(boundBy: 0)
            guard back.waitForExistence(timeout: 3) else { break }
            back.tap()
        }

        // Yoğunluk değişse de ilk ekran aynı blokları gösterir.
        XCTAssertTrue(dashboard.allControls.waitForExistence(timeout: 3),
                      "Sıkı yoğunlukta kontroller kayboldu")

        app = relaunch(app)
        dashboard = DashboardScreen(app: app)
        let tight = app.buttons["Sıkı"]
        if !tight.waitForExistence(timeout: 3) {
            _ = dashboard.openMenu().layout("Sıkı")
        }
        XCTAssertTrue(tight.waitForExistence(timeout: 5),
                      "Yoğunluk seçenekleri yeniden açılışta görünmedi")
        XCTAssertTrue(tight.isSelected,
                      "Yoğunluk seçimi yeniden başlatmada korunmadı")

        let relaxed = app.buttons["Rahat"]
        XCTAssertTrue(relaxed.waitForExistence(timeout: 5))
        relaxed.tap()
        XCTAssertTrue(relaxed.isSelected,
                      "Rahat yoğunluk seçimi uygulanmadı")
    }

    func testMenuExposesExactlyOneSelectedThemeAndLayout() {
        let app = launch(["-uiTestFixture", "-uiTestResetLook"])
        let dashboard = DashboardScreen(app: app)
        dashboard.waitForLoad()
        let menu = dashboard.openMenu()

        XCTAssertTrue(menu.theme("Kurumsal").waitForExistence(timeout: 5))
        XCTAssertEqual(MenuSheet.themeTitles.filter { menu.theme($0).isSelected }.count, 1,
                       "VoiceOver tek bir tema seçili bildirmeli")
        XCTAssertEqual(MenuSheet.layoutTitles.filter { menu.layout($0).isSelected }.count, 1,
                       "VoiceOver tek bir yoğunluk seçili bildirmeli")
    }

    func testLogoutReturnsToLoginScreen() {
        let app = launch(["-uiTestFixture", "-uiTestResetLook"])
        let dashboard = DashboardScreen(app: app)
        dashboard.waitForLoad()

        dashboard.openMenu().tap(.logout)

        let login = LoginScreen(app: app)
        XCTAssertTrue(login.toggButton.waitForExistence(timeout: 5),
                      "Çıkış sonrası giriş ekranı gelmedi")
        XCTAssertFalse(dashboard.tab("Bakım").exists)
        XCTAssertTrue(login.subtitle.exists)
    }

    /// Ayarlar'a girip ilk satıra TEK dokunuşla sayfa açılmalı (önceki sürüm
    /// ilk dokunuşta açmıyor, geri dönüp tekrar açınca açıyordu).
    func testSettingsFirstRowOpensOnFirstTap() {
        let app = launch(["-uiTestFixture"])
        DashboardScreen(app: app).waitForLoad()

        let menu = app.buttons["header.menu"]
        XCTAssertTrue(menu.waitForExistence(timeout: 10), "Ayarlar düğmesi yok")
        menu.tap()

        let vehicleRow = app.buttons["settings.vehicle"]
        XCTAssertTrue(vehicleRow.waitForExistence(timeout: 5), "Ayarlar kökü açılmadı")
        vehicleRow.tap()

        XCTAssertTrue(app.navigationBars["Araç"].waitForExistence(timeout: 5),
                      "İlk dokunuşta Araç sayfası açılmadı")
    }
}
