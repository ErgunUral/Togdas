import XCTest
@testable import ToqdasCore

final class VoiceCommandPolicyTests: XCTestCase {
    private let policy = VoiceCommandPolicy()

    private func context(
        linkReady: Bool = true,
        telemetryAge: TimeInterval? = 1,
        deviceUnlocked: Bool = true,
        confirmed: VoiceCommand? = nil,
        authenticated: VoiceCommand? = nil,
        climate: Bool = false,
        preview: Bool = true
    ) -> VoiceContext {
        VoiceContext(
            linkReady: linkReady,
            telemetryAge: telemetryAge,
            deviceUnlocked: deviceUnlocked,
            confirmedCommand: confirmed,
            authenticatedCommand: authenticated,
            climateServiceAvailable: climate,
            previewActionsEnabled: preview
        )
    }

    // MARK: Salt okunur

    func testStatusIsReadWithoutActionGates() {
        XCTAssertEqual(policy.decide(.status(.battery), context: context(linkReady: false)), .read(.battery))
        XCTAssertEqual(policy.decide(.status(.locks), context: context(linkReady: false)), .read(.locks))
    }

    func testHelpAndUnknownSpeak() {
        if case .speak(let text) = policy.decide(.help, context: context()) {
            XCTAssertTrue(text.contains("Şarj"))
        } else {
            XCTFail("help konuşmalı")
        }
        if case .speak(let text) = policy.decide(.unknown, context: context()) {
            XCTAssertTrue(text.contains("anlayamadım"))
        } else {
            XCTFail("unknown konuşmalı")
        }
    }

    // MARK: Eylem kapıları

    /// Klima bulut komutudur: BLE bağlantısı olmasa da onay isteyip
    /// gönderilebilmelidir (önceki davranış link kapısında reddediyordu).
    func testClimateNeedsConfirmationWithoutLinkGate() {
        let command = VoiceCommand.climate(on: true, temperature: 22)
        let decision = policy.decide(
            command,
            context: context(linkReady: false, telemetryAge: nil, climate: true)
        )
        guard case .confirm(let confirmed, let prompt) = decision else {
            return XCTFail("klima onay istemeli, gelen: \(decision)")
        }
        XCTAssertEqual(confirmed, command)
        XCTAssertTrue(prompt.contains("22"))
    }

    func testClimateExecutesWhenConfirmed() {
        let command = VoiceCommand.climate(on: false, temperature: nil)
        XCTAssertEqual(
            policy.decide(command,
                          context: context(linkReady: false, telemetryAge: nil,
                                           confirmed: command, climate: true)),
            .execute(command)
        )
    }

    func testClimateRejectedWhenServiceUnavailable() {
        guard case .reject(let text) = policy.decide(
            .climate(on: true, temperature: nil), context: context(climate: false)
        ) else {
            return XCTFail("servis yokken reddetmeli")
        }
        XCTAssertTrue(text.contains("servisi"))
    }

    func testActionRejectedWhenLinkNotReady() {
        if case .reject(let text) = policy.decide(.lock, context: context(linkReady: false)) {
            XCTAssertTrue(text.contains("bağlantı"))
        } else {
            XCTFail("bağlantı kapısı reddetmeli")
        }
    }

    func testActionRejectedWhenTelemetryMissingOrStale() {
        if case .reject(let text) = policy.decide(.lock, context: context(telemetryAge: nil)) {
            XCTAssertTrue(text.contains("15 saniyeden eski"))
        } else {
            XCTFail("taze telemetri kapısı reddetmeli")
        }
        if case .reject(let text) = policy.decide(.lock, context: context(telemetryAge: 16)) {
            XCTAssertTrue(text.contains("15 saniyeden eski"))
        } else {
            XCTFail("eski telemetri kapısı reddetmeli")
        }
    }

    func testActionConfirmsBeforeExecuting() {
        guard case .confirm(let command, let prompt) = policy.decide(.lock, context: context()) else {
            return XCTFail("önce onay istemeli")
        }
        XCTAssertEqual(command, .lock)
        XCTAssertTrue(prompt.contains("onay"))

        XCTAssertEqual(policy.decide(.lock, context: context(confirmed: .lock)), .execute(.lock))
    }

    func testUnlockRequiresDeviceUnlock() {
        if case .reject(let text) = policy.decide(.unlock, context: context(deviceUnlocked: false)) {
            XCTAssertTrue(text.contains("telefonun kilidini"))
        } else {
            XCTFail("kilitli cihazda kilit açma reddedilmeli")
        }
    }

    func testUnlockRequiresConfirmationThenFaceID() {
        guard case .confirm = policy.decide(.unlock, context: context()) else {
            return XCTFail("önce onay istemeli")
        }

        guard case .authenticate(let command, let reason) = policy.decide(
            .unlock,
            context: context(confirmed: .unlock)
        ) else {
            return XCTFail("onaydan sonra Face ID istemeli")
        }
        XCTAssertEqual(command, .unlock)
        XCTAssertTrue(reason.contains("kimliğini doğrula"))

        XCTAssertEqual(
            policy.decide(.unlock, context: context(confirmed: .unlock, authenticated: .unlock)),
            .execute(.unlock)
        )
    }

    func testConfirmationDoesNotCarryToAnotherAction() {
        guard case .confirm = policy.decide(.unlock, context: context(confirmed: .lock)) else {
            return XCTFail("onay başka komuta taşınmamalı")
        }
    }

    func testPreviewPromptMentionsPreview() {
        guard case .confirm(_, let prompt) = policy.decide(.trunk(open: true), context: context()) else {
            return XCTFail("bagaj onay istemeli")
        }
        XCTAssertTrue(prompt.contains("önizleme"))

        guard case .confirm(_, let windowPrompt) = policy.decide(.windows(open: false), context: context()) else {
            return XCTFail("cam onay istemeli")
        }
        XCTAssertTrue(windowPrompt.contains("önizleme"))
    }

    func testPreviewCanBeDisabled() {
        if case .reject(let text) = policy.decide(.trunk(open: true), context: context(preview: false)) {
            XCTAssertTrue(text.contains("önizleme"))
        } else {
            XCTFail("önizleme kapalıysa reddetmeli")
        }
    }

    func testClimateUnavailableIsRejected() {
        if case .reject(let text) = policy.decide(.climate(on: true, temperature: 22), context: context()) {
            XCTAssertTrue(text.contains("İklimlendirme"))
        } else {
            XCTFail("klima servisi yokken reddetmeli")
        }
    }

    func testClimateAvailableUsesSameGates() {
        guard case .confirm(_, let prompt) = policy.decide(
            .climate(on: true, temperature: 22),
            context: context(climate: true)
        ) else {
            return XCTFail("klima onay istemeli")
        }
        XCTAssertTrue(prompt.contains("22"))
        XCTAssertEqual(
            policy.decide(.climate(on: true, temperature: 22), context: context(confirmed: .climate(on: true, temperature: 22), climate: true)),
            .execute(.climate(on: true, temperature: 22))
        )
    }

    func testFindVehicleIsPreviewOnly() {
        if case .reject(let text) = policy.decide(.findVehicle, context: context()) {
            XCTAssertTrue(text.contains("önizleme"))
        } else {
            XCTFail("aracı bulma komut göndermemeli")
        }
    }

    // MARK: Oto kilit (Android set_automatic_lock paritesi)

    func testAutomaticLockFallbackGuidesToVerb() {
        if case .speak(let text) = policy.decide(.automaticLock(on: nil), context: context()) {
            XCTAssertTrue(text.contains("oto kilit"))
        } else {
            XCTFail("fiil yoksa sözlü yönlendirme verilmeli")
        }
    }

    func testNearbyStationsGuidesToEpdK() {
        if case .speak(let text) = policy.decide(.nearbyStations, context: context()) {
            XCTAssertTrue(text.contains("EPDK"))
        } else {
            XCTFail("istasyon sorgusu yönlendirme vermeli")
        }
    }

    // MARK: Oto kilit süre tercihi

    func testAutoOffInvalidMinutesRejected() {
        if case .speak(let text) = policy.decide(.autoOff(enabled: nil, minutes: 1441), context: context()) {
            XCTAssertTrue(text.contains("1440"))
        } else {
            XCTFail("1440 dışı süre reddedilmeli")
        }
    }

    func testAutoOffMissingDurationGuidesToPhrase() {
        if case .speak(let text) = policy.decide(.autoOff(enabled: nil, minutes: nil), context: context()) {
            XCTAssertTrue(text.contains("dakika"))
        } else {
            XCTFail("süre yoksa yönlendirme verilmeli")
        }
    }

    func testAutoOffValidMinutesExecutes() {
        if case .execute(let command) = policy.decide(.autoOff(enabled: nil, minutes: 20), context: context()) {
            XCTAssertEqual(command, .autoOff(enabled: nil, minutes: 20))
        } else {
            XCTFail("geçerli süre yürütülmeli")
        }
    }

    func testAutoOffCounterToggleExecutes() {
        if case .execute(let command) = policy.decide(.autoOff(enabled: false, minutes: nil), context: context()) {
            XCTAssertEqual(command, .autoOff(enabled: false, minutes: nil))
        } else {
            XCTFail("sayaç kapatma yürütülmeli")
        }
    }

    func testAutoOffRangeBoundaryAccepted() {
        if case .execute = policy.decide(.autoOff(enabled: nil, minutes: 1440), context: context()) {} else {
            XCTFail("1440 sınır değeri kabul edilmeli")
        }
        if case .execute = policy.decide(.autoOff(enabled: nil, minutes: 1), context: context()) {} else {
            XCTFail("1 sınır değeri kabul edilmeli")
        }
    }

    func testAutomaticLockConfirmsWithoutCarGates() {
        // Araç komutu olmadığından bağlantı/telemetri kapılarına takılmaz.
        if case .confirm(let command, let prompt) = policy.decide(
            .automaticLock(on: true),
            context: context(linkReady: false, telemetryAge: nil)
        ) {
            XCTAssertEqual(command, .automaticLock(on: true))
            XCTAssertTrue(prompt.contains("araç komutu göndermez"))
        } else {
            XCTFail("oto kilit açma onay istemeli")
        }
        XCTAssertEqual(
            policy.decide(.automaticLock(on: false), context: context(confirmed: .automaticLock(on: false))),
            .execute(.automaticLock(on: false))
        )
    }
}
