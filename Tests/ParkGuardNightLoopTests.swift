import XCTest
@testable import ToqdasCore

/// 2026-12-20 gece kaydının yeniden üretimi: arka planda, araç her ~60 sn'de
/// oturumu kapatıyor, sinyal −80/−87 dBm arasında gidip geliyor, uygulama
/// hemen yeniden bağlanıyor (deneme sayacı ready'de sıfırlanmıyor).
final class ParkGuardNightLoopTests: XCTestCase {
    private let nightRSSI = [-81, -87, -84, -87, -81, -90, -86, -88]

    /// Bir kopma + yeniden bağlanma döngüsü; sayaçları ve deneme bütçesini günceller.
    /// Döner: o kopmada uygulanan bekleme (nil = bekleme yok) ve deneme durumu.
    private struct Cycle {
        var park = ParkGuardState()
        var budget = ReconnectBudget()
        var pauses: [TimeInterval] = []
        var stopped = false

        mutating func drop(sessionLength: TimeInterval, rssi: Int, isBackground: Bool = true) {
            park.noteDrop(sessionLength: sessionLength, rssi: rssi, isBackground: isBackground)
            let action = BleReconnectPolicy.action(
                connectedBefore: true,
                awaitingConnection: false,
                needsRepair: false,
                repairStatus: "",
                pairingRequired: false,
                autoConnectEnabled: true,
                radioAvailable: true,
                radioFailureStatus: nil,
                attempts: budget.attempts,
                pairingAttempts: budget.pairingAttempts,
                lastRSSI: rssi,
                consecutiveWeakDrops: budget.weakDrops
            )
            switch action {
            case .reconnect(_, let attempt):
                budget.startAttempt(attempt)
                if let pause = BleBackgroundConnectPolicy.parkPause(
                    isBackground: isBackground,
                    consecutiveWeakDrops: park.weakDrops,
                    pauseLevel: park.pauseLevel) {
                    park.notePauseStarted()
                    pauses.append(pause)
                }
            case .stopped:
                stopped = true
            default:
                break
            }
        }
    }

    func testNightLoopTriggersParkPauseAfterTwoShortDrops() {
        var cycle = Cycle()
        cycle.drop(sessionLength: 59, rssi: nightRSSI[0])
        XCTAssertTrue(cycle.pauses.isEmpty, "ilk kısa kopmada henüz koruma yok")
        cycle.drop(sessionLength: 59, rssi: nightRSSI[1])
        XCTAssertEqual(cycle.pauses, [900], "iki kısa arka plan kopmasından sonra 15 dk bekleme")
    }

    func testRSSIAlternationNoLongerResetsParkCounter() {
        // Eski hata: −81 gelince sayaç sıfırlanıyordu; artık kısa oturumlar sayılıyor.
        var park = ParkGuardState()
        for rssi in nightRSSI {
            park.noteDrop(sessionLength: 59, rssi: rssi, isBackground: true)
        }
        XCTAssertEqual(park.weakDrops, nightRSSI.count)
    }

    func testAttemptCapStopsLoopWhenSessionsNeverStayStable() {
        // Oturumlar 60 sn'den kısa: stableTask hiç sıfırlamaz, 8 deneme sonunda durur.
        var cycle = Cycle()
        for i in 0..<BleReconnectPolicy.maxAttempts {
            cycle.drop(sessionLength: 59, rssi: nightRSSI[i % nightRSSI.count])
        }
        XCTAssertFalse(cycle.stopped, "sekiz denemeye kadar döngü sürer")
        XCTAssertEqual(cycle.budget.attempts, BleReconnectPolicy.maxAttempts)
        cycle.drop(sessionLength: 59, rssi: -87)
        XCTAssertTrue(cycle.stopped, "dokuzuncu kopmada deneme sınırı durdurur")
    }

    func testForegroundResetClearsParkProtection() {
        var cycle = Cycle()
        cycle.drop(sessionLength: 59, rssi: -81)
        cycle.drop(sessionLength: 59, rssi: -87)
        XCTAssertEqual(cycle.park.weakDrops, 2)
        cycle.park.reset()
        XCTAssertEqual(cycle.park, ParkGuardState(), "ön plan koruması sıfırlar")
    }

    func testLongStrongSessionResetsParkState() {
        var park = ParkGuardState()
        park.noteDrop(sessionLength: 59, rssi: -81, isBackground: true)
        park.noteDrop(sessionLength: 59, rssi: -81, isBackground: true)
        park.notePauseStarted()
        park.noteDrop(sessionLength: 3600, rssi: -60, isBackground: true)
        XCTAssertEqual(park, ParkGuardState(), "uzun güçlü oturum korumayı sıfırlar")
    }

    func testUnknownRSSIAndLongSessionLeavesStateUnchanged() {
        var park = ParkGuardState()
        park.noteDrop(sessionLength: 59, rssi: -81, isBackground: true)
        park.noteDrop(sessionLength: 3600, rssi: nil, isBackground: true)
        XCTAssertEqual(park.weakDrops, 1, "bilinmeyen RSSI ve uzun oturum sayacı sıfırlamaz")
    }

    func testForegroundShortDropsWithStrongSignalDoNotCountAsPark() {
        var park = ParkGuardState()
        park.noteDrop(sessionLength: 59, rssi: -60, isBackground: false)
        XCTAssertEqual(park.weakDrops, 0, "ön planda güçlü sinyalli kısa kopma park sayılmaz")
    }
}
