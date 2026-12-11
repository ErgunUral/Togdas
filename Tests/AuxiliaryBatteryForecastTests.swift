import XCTest
@testable import ToqdasCore

final class AuxiliaryBatteryForecastTests: XCTestCase {
    private func trend(_ values: [Double?]) -> AuxiliaryBatteryTrend {
        AuxiliaryBatteryTrend(dailyValues: values, direction: nil, change: nil, minPercent: nil, maxPercent: nil)
    }

    func testSteadyDeclineProjectsDaysToCritical() {
        // 60 → 48, günde −2 puan; 48'den 25'e 11,5 gün → 12.
        let t = trend([60, 58, 56, 54, 52, 50, 48])
        XCTAssertEqual(t.dailySlope ?? 0, -2, accuracy: 0.001)
        XCTAssertEqual(t.daysToCritical, 12)
        XCTAssertEqual(t.forecastText(), "Bu hızla ~12 günde kritik (%25) · tahmin")
        XCTAssertFalse(t.shouldNotifyForecast, "7 günden uzak: bildirim yok")
    }

    func testFastDeclineAboveWarningBandNotifies() {
        let t = trend([75, 70, 65, 60, 55, 50, 45])   // −5/gün, 45 → ~4 gün
        XCTAssertEqual(t.daysToCritical, 4)
        XCTAssertTrue(t.shouldNotifyForecast)
    }

    func testInsideWarningBandLeavesItToExistingAlert() {
        let t = trend([60, 55, 50, 45, 40, 38, 36])
        XCTAssertNotNil(t.daysToCritical)
        XCTAssertFalse(t.shouldNotifyForecast)
    }

    func testStableOrRisingOrSlowDeclineHasNoForecast() {
        XCTAssertNil(trend([80, 80, 79, 80, 80, 79, 80]).daysToCritical)
        XCTAssertNil(trend([70, 72, 74, 76, 78, 80, 82]).daysToCritical)
        XCTAssertNil(trend([80, 79.8, 79.6, 79.4, 79.2, 79, 78.8]).daysToCritical)
    }

    func testTooFewKnownDaysAndGapsAreHandled() {
        XCTAssertNil(trend([nil, nil, nil, nil, 60, 50, 40]).dailySlope, "3 bilinen gün yetmez")
        // Eksik günler 0 sayılmaz; doğru x konumlarıyla hesaplanır.
        let gaps = trend([70, nil, 66, nil, 62, nil, 58])
        XCTAssertEqual(gaps.dailySlope ?? 0, -2, accuracy: 0.001)
    }

    func testFarHorizonAndAlreadyCriticalGiveNil() {
        XCTAssertNil(trend([95, 94, 93, 92, 91, 90, 89]).daysToCritical, "64 gün: ufuk dışı")
        XCTAssertNil(trend([40, 35, 30, 25, 22, 20, 18]).daysToCritical, "zaten kritik")
    }
}
