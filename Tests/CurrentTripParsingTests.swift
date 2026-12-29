import XCTest
// SwiftPM'de Core ayrı bir modül (ToqdasCore); Xcode uygulama hedefinde Core kaynakları
// doğrudan Toqdas modülüne derlenir ve ToqdasCore diye bir modül yoktur.
#if canImport(ToqdasCore)
@testable import ToqdasCore
#else
@testable import Toqdas
#endif

final class CurrentTripParsingTests: XCTestCase {
    private func extras(_ json: String) throws -> VehicleExtras {
        try XCTUnwrap(VehicleExtras(data: Data(json.utf8)))
    }

    func testConsistentCurrentTripShowsDistanceInKilometers() throws {
        let e = try extras(#"{"lastTripInfo":{"myTrip":{"distance":5200,"avgSpeed":32,"avgConsumptions":14.2,"duration":{"hours":0,"minutes":12}}}}"#)
        XCTAssertEqual(try XCTUnwrap(e.currentTrip?.distance), 5.2, accuracy: 0.001)
        XCTAssertEqual(e.currentTrip?.durationMinutes, 12)
        XCTAssertEqual(e.currentTrip?.avgSpeed, 32)
    }

    func testZeroAverageSpeedKeepsDurationAndConsumption() throws {
        // Araç yeni çalıştı: hız 0. Kart boşalmamalı; yalnızca mesafe gizlenmeli.
        let e = try extras(#"{"lastTripInfo":{"myTrip":{"distance":300,"avgSpeed":0,"avgConsumptions":0,"duration":{"hours":0,"minutes":2}}}}"#)
        XCTAssertNil(e.currentTrip?.distance)
        XCTAssertEqual(e.currentTrip?.durationMinutes, 2)
        XCTAssertNotNil(e.currentTrip)
    }

    func testInconsistentDistanceIsHiddenButDurationRemains() throws {
        // Süre ve hızla çelişen (geçmiş/kümülatif) mesafe gösterilmez.
        let e = try extras(#"{"lastTripInfo":{"myTrip":{"distance":103164,"avgSpeed":32,"avgConsumptions":14.2,"duration":{"hours":0,"minutes":12}}}}"#)
        XCTAssertNil(e.currentTrip?.distance)
        XCTAssertEqual(e.currentTrip?.durationMinutes, 12)
    }

    func testCumulativeCurrentTripDoesNotLeakIntoCurrentDrive() throws {
        // Birikmiş lastTripInfo.currentTrip (3365 km / 103 sa) yerine güncel myTrip kullanılır.
        let e = try extras(#"{"lastTripInfo":{"currentTrip":{"distance":3365287,"avgSpeed":32,"avgConsumptions":25,"duration":{"hours":103,"minutes":47}},"myTrip":{"distance":4315,"avgSpeed":3,"avgConsumptions":117,"duration":{"hours":1,"minutes":19}}}}"#)
        XCTAssertEqual(try XCTUnwrap(e.currentTrip?.distance), 4.315, accuracy: 0.001)
        XCTAssertEqual(e.currentTrip?.durationMinutes, 79)
    }

    func testCurrentTripCarriesServerUpdateTime() throws {
        let e = try extras(#"{"lastTripInfo":{"myTrip":{"distance":4315,"avgSpeed":3,"avgConsumptions":117,"duration":{"hours":1,"minutes":19},"updatedOn":"2026-12-25T08:22:09.725Z"}}}"#)
        let expected = ISO8601DateFormatter().date(from: "2026-12-25T08:22:09Z")
        XCTAssertNotNil(e.currentTrip?.updatedAt)
        XCTAssertEqual(try XCTUnwrap(e.currentTrip?.updatedAt).timeIntervalSince1970,
                       try XCTUnwrap(expected).timeIntervalSince1970, accuracy: 1)
    }

    func testEmptyCurrentTripIsNil() throws {
        let e = try extras(#"{"lastTripInfo":{"myTrip":{}}}"#)
        XCTAssertNil(e.currentTrip)
    }
}
