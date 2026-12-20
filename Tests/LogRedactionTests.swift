import XCTest
@testable import ToqdasCore

final class LogRedactionTests: XCTestCase {
    func testVINInDriveExperiencePathIsMasked() {
        let path = "/info/api/v1/DriveExperience/TMMXX1234567890AB"
        XCTAssertEqual(LogRedaction.redactVIN(in: path), "/info/api/v1/DriveExperience/…90AB")
    }

    func testOnlyLastFourCharactersSurvive() {
        // 17 karakter, I/O/Q içermez: "ABCDEFGHJKLMNPRST" → son 4 karakter "PRST".
        XCTAssertEqual(LogRedaction.redactVIN(in: "/x/ABCDEFGHJKLMNPRST"), "/x/…PRST")
    }

    func testPathWithoutVINIsUnchanged() {
        XCTAssertEqual(LogRedaction.redactVIN(in: "/vin-manage/api/v1/Vin/retrieveOwnerAndFriendVins"), "/vin-manage/api/v1/Vin/retrieveOwnerAndFriendVins")
        XCTAssertEqual(LogRedaction.redactVIN(in: "?"), "?")
    }

    func testMultipleVINsAreAllMasked() {
        let text = "a=TMMXX1234567890AB&b=TMMYY1234567890CD"
        let result = LogRedaction.redactVIN(in: text)
        XCTAssertFalse(result.contains("TMMXX1234567"))
        XCTAssertFalse(result.contains("TMMYY1234567"))
        XCTAssertTrue(result.contains("0AB"))
        XCTAssertTrue(result.contains("0CD"))
    }
}
