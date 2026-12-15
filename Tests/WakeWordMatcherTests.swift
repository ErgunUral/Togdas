import XCTest
@testable import ToqdasCore

final class WakeWordMatcherTests: XCTestCase {
    func testDetectsWakeWordAndKeepsQuestion() {
        XCTAssertTrue(WakeWordMatcher.detects("Toggy şarjım kaç"))
        XCTAssertEqual(WakeWordMatcher.remainder(after: "Toggy şarjım kaç"), "sarjim kac")
    }

    func testWakeWordAloneHasEmptyRemainder() {
        XCTAssertEqual(WakeWordMatcher.remainder(after: "toggy"), "")
    }

    func testCommonMisrecognitionsAccepted() {
        XCTAssertTrue(WakeWordMatcher.detects("toggi bagajı aç"))
        XCTAssertTrue(WakeWordMatcher.detects("toogy menzil"))
    }

    func testShortBrandLikeWordRejected() {
        XCTAssertFalse(WakeWordMatcher.detects("togg şarjı kaç"))
    }

    func testOrdinarySpeechRejected() {
        XCTAssertFalse(WakeWordMatcher.detects("arabanın şarjı kaç"))
        XCTAssertNil(WakeWordMatcher.remainder(after: "arabanın şarjı kaç"))
    }

    func testLevenshtein() {
        XCTAssertEqual(WakeWordMatcher.levenshtein("toggy", "toggy"), 0)
        XCTAssertEqual(WakeWordMatcher.levenshtein("toggy", "togg"), 1)
    }
}

final class WakeGreetingTests: XCTestCase {
    func testGreetingWithWakeWordStartsConversation() {
        XCTAssertTrue(WakeWordMatcher.detects("merhaba toggy"))
        XCTAssertEqual(WakeWordMatcher.remainder(after: "merhaba toggy"), "")
    }

    func testGreetingWithQuestionKeepsQuestion() {
        XCTAssertEqual(WakeWordMatcher.remainder(after: "Merhaba Toggy arabanın şarjı kaç"), "arabanin sarji kac")
    }

    func testPlainGreetingWithoutWakeWordDoesNotWake() {
        XCTAssertFalse(WakeWordMatcher.detects("merhaba nasılsın"))
    }
}

final class WakeRecognizerVariantTests: XCTestCase {
    func testObservedRecognizerOutputsWake() {
        // Cihaz günlüğünde 'Toggy' bu yazılışlarla duyulmuştu.
        XCTAssertTrue(WakeWordMatcher.detects("Merhaba Doggie"))
        XCTAssertTrue(WakeWordMatcher.detects("Merhaba Dogg"))
        XCTAssertEqual(WakeWordMatcher.remainder(after: "Merhaba Doggie şarjım kaç"), "sarjim kac")
    }
}

final class WakeGreetingVariantTests: XCTestCase {
    func testMerhabaTokiAndTogWake() {
        // Cihaz günlüğünde görülen tanıma çıktıları.
        XCTAssertTrue(WakeWordMatcher.detects("Merhaba TOKİ"))
        XCTAssertTrue(WakeWordMatcher.detects("Merhaba TOG"))
        XCTAssertEqual(WakeWordMatcher.remainder(after: "Merhaba TOG arabanın şarjı kaç"), "arabanin sarji kac")
    }

    func testTokiWithoutGreetingDoesNotWake() {
        XCTAssertFalse(WakeWordMatcher.detects("toki evine gidelim"))
        XCTAssertFalse(WakeWordMatcher.detects("arabanın şarjı toki"))
    }
}
