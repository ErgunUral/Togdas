import XCTest
@testable import ToqdasCore

final class TariffInputTests: XCTestCase {
    func testValidInputAcceptsDecimalComma() {
        let result = TariffInput.window(startHour: 22, endHour: 6, priceText: "4,20")
        guard case .success(let window) = result else { return XCTFail("expected success") }
        XCTAssertEqual(window.startHour, 22)
        XCTAssertEqual(window.endHour, 6)
        XCTAssertEqual(window.pricePerKWh, 4.2, accuracy: 0.0001)
    }

    func testSameHoursRejected() {
        XCTAssertEqual(TariffInput.window(startHour: 3, endHour: 3, priceText: "4"),
                       .failure(.sameHours))
    }

    func testInvalidPriceRejected() {
        XCTAssertEqual(TariffInput.window(startHour: 22, endHour: 6, priceText: ""), .failure(.invalidPrice))
        XCTAssertEqual(TariffInput.window(startHour: 22, endHour: 6, priceText: "-1"), .failure(.invalidPrice))
        XCTAssertEqual(TariffInput.window(startHour: 22, endHour: 6, priceText: "abc"), .failure(.invalidPrice))
        XCTAssertEqual(TariffInput.window(startHour: 22, endHour: 6, priceText: "101"), .failure(.invalidPrice))
    }
}
