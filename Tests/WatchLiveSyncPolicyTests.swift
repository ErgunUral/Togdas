import XCTest
@testable import ToqdasCore

final class WatchLiveSyncPolicyTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 2_000_000)

    func testLiveChannelUsesShortThrottle() {
        XCTAssertEqual(WatchLiveSyncPolicy.minimumInterval(liveChannel: true), 5)
        XCTAssertEqual(WatchLiveSyncPolicy.minimumInterval(liveChannel: false), 30)
    }

    func testThrottleHonoursLiveInterval() {
        var throttle = WatchSnapshotThrottle()
        XCTAssertTrue(throttle.shouldSend(now: t0, fingerprint: "a", importantFingerprint: "I", minimumInterval: 5))
        XCTAssertFalse(throttle.shouldSend(now: t0 + 3, fingerprint: "b", importantFingerprint: "I", minimumInterval: 5))
        XCTAssertTrue(throttle.shouldSend(now: t0 + 6, fingerprint: "b", importantFingerprint: "I", minimumInterval: 5))
        // Varsayılan (saat kapalı) 30 sn korunur.
        XCTAssertFalse(throttle.shouldSend(now: t0 + 12, fingerprint: "c", importantFingerprint: "I"))
    }

    func testComplicationPushOnlyOnImportantChangeWithQuota() {
        XCTAssertFalse(WatchLiveSyncPolicy.shouldPushComplication(
            previousFingerprint: nil, newFingerprint: "x", complicationEnabled: true, remainingTransfers: 50),
            "ilk yayında kanal harcanmaz (context zaten gider)")
        XCTAssertFalse(WatchLiveSyncPolicy.shouldPushComplication(
            previousFingerprint: "x", newFingerprint: "x", complicationEnabled: true, remainingTransfers: 50))
        XCTAssertTrue(WatchLiveSyncPolicy.shouldPushComplication(
            previousFingerprint: "x", newFingerprint: "y", complicationEnabled: true, remainingTransfers: 50))
        XCTAssertFalse(WatchLiveSyncPolicy.shouldPushComplication(
            previousFingerprint: "x", newFingerprint: "y", complicationEnabled: false, remainingTransfers: 50))
        XCTAssertFalse(WatchLiveSyncPolicy.shouldPushComplication(
            previousFingerprint: "x", newFingerprint: "y", complicationEnabled: true,
            remainingTransfers: WatchLiveSyncPolicy.complicationReserve), "yedek kota korunur")
    }

    private func snap(locked: Bool? = true, openDoors: Int = 0, battery: Double? = 60,
                      aux: Double? = 80, charging: Bool? = false, command: String? = nil) -> WatchSnapshot {
        WatchSnapshot(vin: "", vehicleName: "T", locked: locked, doorCount: 4, openDoors: openDoors,
                      trunkAjar: false, powerState: 0, ready: true, bleState: "",
                      updatedAt: 1, telemetryAge: 1, batteryPercent: battery, rangeKM: 100,
                      outsideTemperatureC: 5, auxiliaryBatteryPercent: aux,
                      lastCommandText: command, chargingActive: charging)
    }

    func testPushFingerprintTracksImportantFieldsOnly() {
        let base = snap().complicationPushFingerprint
        XCTAssertNotEqual(base, snap(locked: false).complicationPushFingerprint)
        XCTAssertNotEqual(base, snap(openDoors: 1).complicationPushFingerprint)
        XCTAssertNotEqual(base, snap(charging: true).complicationPushFingerprint)
        XCTAssertNotEqual(base, snap(command: "Kilitleme · doğrulandı").complicationPushFingerprint)
        XCTAssertNotEqual(base, snap(aux: 20).complicationPushFingerprint, "12 V kritik eşiği")
        // Yavaş değerler kotayı harcamaz.
        XCTAssertEqual(base, snap(battery: 59).complicationPushFingerprint)
        XCTAssertEqual(base, snap(aux: 79).complicationPushFingerprint)
    }

    func testLinkStatusText() {
        XCTAssertEqual(WatchLiveSyncPolicy.linkStatusText(reachable: true, age: 3), "Canlı · 3 sn")
        XCTAssertEqual(WatchLiveSyncPolicy.linkStatusText(reachable: false, age: 125),
                       "iPhone uygulaması uykuda · son veri 2 dk")
        XCTAssertEqual(WatchLiveSyncPolicy.linkStatusText(reachable: false, age: nil), "iPhone bekleniyor")
        XCTAssertEqual(WatchLiveSyncPolicy.linkStatusText(reachable: true, age: -2), "Canlı · 0 sn",
                       "saat sapması negatif yaşı 0'a kelepçeler")
    }

    func testApproachNoticeOnlyForPendingProximityUnlock() {
        let pending = "Otomatik kilit açma (yakınlık) · doğrulama yok · 22:26"
        XCTAssertTrue(ApproachUnlockNotice.shouldAnnounce(lastCommandText: pending, snapshotAge: 5, lastAnnouncedText: nil))
        XCTAssertFalse(ApproachUnlockNotice.shouldAnnounce(lastCommandText: pending, snapshotAge: 5,
                                                           lastAnnouncedText: pending), "aynı istek bir kez")
        XCTAssertFalse(ApproachUnlockNotice.shouldAnnounce(lastCommandText: pending, snapshotAge: 120,
                                                           lastAnnouncedText: nil), "eski veri duyurulmaz")
        XCTAssertFalse(ApproachUnlockNotice.isPending("Otomatik kilit açma (yakınlık) · doğrulandı · 22:26"))
        XCTAssertFalse(ApproachUnlockNotice.isPending("Kilit açma · doğrulama yok · 22:26"), "elle komut")
        XCTAssertFalse(ApproachUnlockNotice.isPending("Kilitleme (yakınlık) · doğrulama yok · 22:26"))
        XCTAssertFalse(ApproachUnlockNotice.isPending(nil))
    }

    func testPollAndStaleThresholdsAreConsistent() {
        XCTAssertLessThan(WatchLiveSyncPolicy.pollInterval, WatchLiveSyncPolicy.staleRefreshThreshold)
    }
}
