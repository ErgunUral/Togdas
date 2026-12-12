import XCTest
@testable import ToqdasCore

final class LockEffectVideoTests: XCTestCase {
    func testRejection() {
        XCTAssertNil(LockEffectVideo.rejection(duration: 4, bytes: 5_000_000))
        XCTAssertEqual(LockEffectVideo.rejection(duration: 20, bytes: 1), "Video 20 sn; en çok 15 sn olmalı.")
        XCTAssertEqual(LockEffectVideo.rejection(duration: nil, bytes: 1), "Video süresi okunamadı.")
        XCTAssertEqual(LockEffectVideo.rejection(duration: .nan, bytes: 1), "Video süresi okunamadı.")
        XCTAssertNotNil(LockEffectVideo.rejection(duration: 5, bytes: 200 * 1_024 * 1_024))
    }

    func testFileNamesSeparateKindAndVehicle() {
        XCTAssertEqual(LockEffectVideo.fileName(kind: .lock, vin: "NLT/123"), "lock-effect-lock-NLT123.mov")
        XCTAssertEqual(LockEffectVideo.fileName(kind: .unlock, vin: ""), "lock-effect-unlock-default.mov")
    }

    func testInstallReplaceAndRemove() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let src = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".mov")
        try Data([1, 2, 3]).write(to: src)
        XCTAssertNil(LockEffectVideo.existing(kind: .lock, vin: "V", in: dir))
        try LockEffectVideo.install(from: src, kind: .lock, vin: "V", in: dir)
        try Data([9]).write(to: src)
        let u = try LockEffectVideo.install(from: src, kind: .lock, vin: "V", in: dir)
        XCTAssertEqual(try Data(contentsOf: u), Data([9]))
        XCTAssertNotNil(LockEffectVideo.existing(kind: .lock, vin: "V", in: dir))
        XCTAssertNil(LockEffectVideo.existing(kind: .unlock, vin: "V", in: dir))
        LockEffectVideo.remove(vin: "V", in: dir)
        XCTAssertNil(LockEffectVideo.existing(kind: .lock, vin: "V", in: dir))
    }
}
