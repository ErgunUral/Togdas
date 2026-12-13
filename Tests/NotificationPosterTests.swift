import XCTest
import UserNotifications
@testable import ToqdasCore

/// `NotificationPoster`: tek gönderim noktası — içerik kurulumu, başarı
/// geri çağrısı ve time-sensitive bayrağı.
final class NotificationPosterTests: XCTestCase {
    private final class FakeCenter: NotificationPosting {
        struct AuthCall {
            var options: UNAuthorizationOptions
        }
        var requests: [UNNotificationRequest] = []
        var authCalls: [AuthCall] = []
        /// Sahte merkez: nil = başarı, dolu = hata.
        var addError: Error?

        func add(_ request: UNNotificationRequest, completion: ((Error?) -> Void)?) {
            requests.append(request)
            completion?(addError)
        }

        func requestAuthorization(options: UNAuthorizationOptions, completion: ((Bool) -> Void)?) {
            authCalls.append(AuthCall(options: options))
            completion?(true)
        }
    }

    func testPostBuildsContentAndCallsAdd() {
        let center = FakeCenter()
        NotificationPoster.post(
            NotificationPoster.Draft(
                identifier: "test-id",
                title: "Başlık",
                body: "Gövde"
            ),
            using: center
        )
        XCTAssertEqual(center.requests.count, 1)
        let request = center.requests[0]
        XCTAssertEqual(request.identifier, "test-id")
        XCTAssertEqual(request.content.title, "Başlık")
        XCTAssertEqual(request.content.body, "Gövde")
        // Varsayılan: ses açık, time-sensitive yok (mevcut davranış).
        XCTAssertNotNil(request.content.sound)
        XCTAssertEqual(request.content.interruptionLevel, .active)
        XCTAssertNil(request.trigger)
    }

    func testOnSuccessOnlyOnSuccess() {
        struct SendError: Error {}
        let ok = FakeCenter()
        final class Counter: @unchecked Sendable { var value = 0 }
        let okCount = Counter()
        NotificationPoster.post(
            NotificationPoster.Draft(identifier: "a", title: "t", body: "b"),
            using: ok,
            onSuccess: { okCount.value += 1 }
        )
        XCTAssertEqual(okCount.value, 1)

        let failing = FakeCenter()
        failing.addError = SendError()
        let failCount = Counter()
        NotificationPoster.post(
            NotificationPoster.Draft(identifier: "b", title: "t", body: "b"),
            using: failing,
            onSuccess: { failCount.value += 1 }
        )
        XCTAssertEqual(failing.requests.count, 1)
        XCTAssertEqual(failCount.value, 0)
    }

    func testTimeSensitiveFlag() {
        let center = FakeCenter()
        NotificationPoster.post(
            NotificationPoster.Draft(identifier: "id", title: "t", body: "b", timeSensitive: true),
            using: center
        )
        XCTAssertEqual(center.requests[0].content.interruptionLevel, .timeSensitive)
    }

    func testSoundCanBeDisabled() {
        let center = FakeCenter()
        NotificationPoster.post(
            NotificationPoster.Draft(identifier: "id", title: "t", body: "b", sound: false),
            using: center
        )
        XCTAssertNil(center.requests[0].content.sound)
    }

    func testRequestAuthorizationPassesOptions() {
        let center = FakeCenter()
        NotificationPoster.requestAuthorization(using: center)
        XCTAssertEqual(center.authCalls.count, 1)
        XCTAssertTrue(center.authCalls[0].options.contains(.alert))
        XCTAssertTrue(center.authCalls[0].options.contains(.sound))
    }    /// Özel ses adı belirtilirse paket sesi kullanılır; default geçersiz kılınır.
    func testNamedSoundOverridesDefault() {
        let center = FakeCenter()
        NotificationPoster.post(
            NotificationPoster.Draft(
                identifier: "named-sound",
                title: "Araç kilitlendi",
                body: "Gövde",
                soundName: "kilit-tek.caf"),
            using: center
        )
        XCTAssertEqual(center.requests.count, 1)
        XCTAssertEqual(
            center.requests[0].content.sound,
            UNNotificationSound(named: UNNotificationSoundName(rawValue: "kilit-tek.caf")))
    }

    /// Gecikme verilirse zamanlanmış tetikleyici kurulur (saatte çift bip
    /// simülasyonu: 0,5 sn arayla ikinci bildirim).
    func testDelayBuildsTimedTrigger() {
        let center = FakeCenter()
        NotificationPoster.post(
            NotificationPoster.Draft(
                identifier: "delayed",
                title: "Araç kilidi açıldı",
                body: "Gövde"),
            using: center,
            delay: 0.5
        )
        XCTAssertEqual(center.requests.count, 1)
        let trigger = center.requests[0].trigger as? UNTimeIntervalNotificationTrigger
        XCTAssertEqual(trigger?.timeInterval ?? -1, 0.5, accuracy: 0.001)
        XCTAssertEqual(trigger?.repeats, false)
    }


}
