import XCTest
@testable import ToqdasCore

final class LeftOpenPolicyTests: XCTestCase {
    func testLockedAndClosedProducesNoWarning() {
        XCTAssertTrue(LeftOpenPolicy.reasons(locked: true, openDoors: 0, doorCount: 4,
                                             trunkAjar: false, telemetryAge: 10).isEmpty)
    }

    func testUnlockedDoorsAndTrunkAreReportedInPriorityOrder() {
        let r = LeftOpenPolicy.reasons(locked: false, openDoors: 2, doorCount: 4,
                                       trunkAjar: true, telemetryAge: 10)
        XCTAssertEqual(r, [.doorsOpen(2), .trunkOpen, .unlocked])
    }

    func testUnknownOrStaleStateNeverWarns() {
        XCTAssertTrue(LeftOpenPolicy.reasons(locked: false, openDoors: 0, doorCount: 4,
                                             trunkAjar: false, telemetryAge: nil).isEmpty)
        XCTAssertTrue(LeftOpenPolicy.reasons(locked: false, openDoors: 0, doorCount: 4, trunkAjar: false,
                                             telemetryAge: LeftOpenPolicy.maxTelemetryAge + 1).isEmpty)
        XCTAssertTrue(LeftOpenPolicy.reasons(locked: nil, openDoors: 0, doorCount: 0,
                                             trunkAjar: nil, telemetryAge: 5).isEmpty,
                      "bilinmeyen kilit 'açık' sayılmaz")
    }

    func testDoorCountZeroMeansDoorsUnknown() {
        XCTAssertEqual(LeftOpenPolicy.reasons(locked: true, openDoors: 3, doorCount: 0,
                                              trunkAjar: false, telemetryAge: 5), [])
    }

    func testSecuredRequiresVerifiedLock() {
        XCTAssertTrue(LeftOpenPolicy.isSecured(locked: true, openDoors: 0, doorCount: 4, trunkAjar: false))
        XCTAssertFalse(LeftOpenPolicy.isSecured(locked: nil, openDoors: 0, doorCount: 4, trunkAjar: false))
        XCTAssertFalse(LeftOpenPolicy.isSecured(locked: true, openDoors: 1, doorCount: 4, trunkAjar: false))
        XCTAssertFalse(LeftOpenPolicy.isSecured(locked: true, openDoors: 0, doorCount: 4, trunkAjar: true))
    }

    func testContentTextsAreHonestAndVinFree() {
        let only = LeftOpenPolicy.content(reasons: [.unlocked], telemetryAge: 150)
        XCTAssertEqual(only?.title, "Araç kilitsiz kalmış olabilir")
        XCTAssertEqual(only?.body, "Son bilinen durum (2 dk önce): kilit açık. Kilitlemek için dokun; komut onayınla gönderilir.")
        let many = LeftOpenPolicy.content(reasons: [.doorsOpen(1), .trunkOpen, .unlocked], telemetryAge: 30)
        XCTAssertEqual(many?.title, "Araç açık kalmış olabilir")
        XCTAssertTrue(many?.body.contains("az önce") == true)
        XCTAssertTrue(many?.body.contains("bir kapı açık, bagaj açık, kilit açık") == true)
        XCTAssertNil(LeftOpenPolicy.content(reasons: [], telemetryAge: 10))
    }

    func testSecurityAnswerSecuredAndProblems() {
        let ok = VehicleSecurityAnswer.make(locked: true, openDoors: 0, trunkOpen: false, age: 30)
        XCTAssertEqual(ok.secured, true)
        XCTAssertEqual(ok.text, "Araç kilitli. Son bilinen durum az önce.")
        let bad = VehicleSecurityAnswer.make(locked: false, openDoors: 1, trunkOpen: true, age: 600)
        XCTAssertEqual(bad.secured, false)
        XCTAssertEqual(bad.text, "Araç güvende değil: bir kapı açık, bagaj açık, kilit açık. Son bilinen durum 10 dk önce.")
    }

    func testSecurityAnswerUnknownIsHonestButCautiousForAutomation() {
        let unknown = VehicleSecurityAnswer.make(locked: nil, openDoors: nil, trunkOpen: nil, age: 10)
        XCTAssertNil(unknown.secured)
        XCTAssertFalse(unknown.automationValue)
        XCTAssertTrue(unknown.text.contains("bilinmiyor"))
        XCTAssertNil(VehicleSecurityAnswer.make(locked: true, openDoors: 0, trunkOpen: false, age: 90_000).secured)
        XCTAssertEqual(VehicleSecurityAnswer.make(locked: true, openDoors: nil, trunkOpen: false, age: 7_300).text,
                       "Araç kilitli (kapı bilgisi yok). Son bilinen durum 2 sa önce.")
    }

    func testIdentifierIsStableAndVinFree() {
        XCTAssertEqual(LeftOpenPolicy.notificationIdentifier, "toqdas.leftopen.v1")
        XCTAssertGreaterThanOrEqual(LeftOpenPolicy.delay, 60, "araç oturumu ~60 sn'de kapanıyor")
    }
}
