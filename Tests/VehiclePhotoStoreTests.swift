import XCTest
@testable import ToqdasCore

final class VehiclePhotoStoreTests: XCTestCase {
    private func makeStore() throws -> (VehiclePhotoStore, URL) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("VehiclePhotoStoreTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return (VehiclePhotoStore(fileManager: .default, baseDirectory: dir), dir)
    }

    private func cleanup(_ dir: URL) {
        try? FileManager.default.removeItem(at: dir)
    }

    func testSaveLoadRemoveRoundTrip() throws {
        let (store, dir) = try makeStore()
        defer { cleanup(dir) }
        let vin = "TESTVIN1234567890"
        let data = Data([0xFF, 0xD8, 0xFF, 0xD9])

        XCTAssertFalse(store.hasPhoto(for: vin))
        XCTAssertNil(store.loadPhotoData(for: vin))

        let url = try store.savePhotoData(data, for: vin)
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
        XCTAssertTrue(store.hasPhoto(for: vin))
        XCTAssertEqual(store.loadPhotoData(for: vin), data)

        let removed = try store.removePhoto(for: vin)
        XCTAssertTrue(removed)
        XCTAssertFalse(store.hasPhoto(for: vin))
        XCTAssertNil(store.loadPhotoData(for: vin))
    }

    func testRemoveMissingPhotoReturnsFalse() throws {
        let (store, dir) = try makeStore()
        defer { cleanup(dir) }
        XCTAssertFalse(try store.removePhoto(for: "VINMISSING1234567"))
    }

    func testInvalidVINThrows() throws {
        let (store, dir) = try makeStore()
        defer { cleanup(dir) }

        XCTAssertNil(store.photoURL(for: "!!!"))
        XCTAssertFalse(store.hasPhoto(for: "!!!"))
        XCTAssertThrowsError(try store.savePhotoData(Data([1]), for: "!!!")) { error in
            guard case VehiclePhotoStoreError.invalidVIN = error else {
                return XCTFail("Expected invalidVIN, got \(error)")
            }
        }
        XCTAssertThrowsError(try store.removePhoto(for: "")) { error in
            guard case VehiclePhotoStoreError.invalidVIN = error else {
                return XCTFail("Expected invalidVIN, got \(error)")
            }
        }
    }

    func testEmptyDataThrowsEncodingFailed() throws {
        let (store, dir) = try makeStore()
        defer { cleanup(dir) }
        XCTAssertThrowsError(try store.savePhotoData(Data(), for: "VINEMPTYDATA12345")) { error in
            guard case VehiclePhotoStoreError.encodingFailed = error else {
                return XCTFail("Expected encodingFailed, got \(error)")
            }
        }
    }

    func testVINSanitizationAndIsolation() throws {
        let (store, dir) = try makeStore()
        defer { cleanup(dir) }
        let vinA = "abc/123"
        let vinB = "ABC_123"
        let dataA = Data([1, 2, 3])
        let dataB = Data([4, 5, 6])

        let urlA = try store.savePhotoData(dataA, for: vinA)
        XCTAssertEqual(urlA.lastPathComponent, "ABC_123.jpg")

        _ = try store.savePhotoData(dataB, for: vinB)
        XCTAssertEqual(store.loadPhotoData(for: vinA), dataB)
        XCTAssertEqual(store.loadPhotoData(for: vinB), dataB)
    }

    func testDifferentVINsAreIsolated() throws {
        let (store, dir) = try makeStore()
        defer { cleanup(dir) }
        let vinA = "VINAAAAAAAAAAAAAA"
        let vinB = "VINBBBBBBBBBBBBBB"
        try store.savePhotoData(Data([1]), for: vinA)
        try store.savePhotoData(Data([2]), for: vinB)

        XCTAssertEqual(store.loadPhotoData(for: vinA), Data([1]))
        XCTAssertEqual(store.loadPhotoData(for: vinB), Data([2]))
        _ = try store.removePhoto(for: vinA)
        XCTAssertNil(store.loadPhotoData(for: vinA))
        XCTAssertEqual(store.loadPhotoData(for: vinB), Data([2]))
    }
}
