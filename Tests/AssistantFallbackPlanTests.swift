import XCTest
@testable import ToqdasCore

final class AssistantQueryScrubberTests: XCTestCase {
    func testRemovesTurkishPlate() {
        let out = AssistantQueryScrubber.scrub("06 FFR 757 plakalı araç nerede")
        XCTAssertFalse(out.contains("FFR"))
        XCTAssertFalse(out.contains("757"))
    }

    func testRemovesVIN() {
        let out = AssistantQueryScrubber.scrub("VIN 1HGCM82633A004352 ne demek")
        XCTAssertFalse(out.contains("1HGCM82633A004352"))
        XCTAssertTrue(out.contains(AssistantQueryScrubber.placeholder))
    }

    func testRemovesCoordinates() {
        let out = AssistantQueryScrubber.scrub("39.98706, 32.58549 hava nasıl")
        XCTAssertFalse(out.contains("39.98706"))
        XCTAssertTrue(out.contains("hava nasıl"))
    }

    func testRemovesEmailAndLongNumbers() {
        let out = AssistantQueryScrubber.scrub("ali@example.com ve 05321234567 ile ne yapmalıyım")
        XCTAssertFalse(out.contains("ali@example.com"))
        XCTAssertFalse(out.contains("05321234567"))
    }

    func testKeepsGeneralQuestionIntact() {
        let text = "Türkiye'nin başkenti neresi"
        XCTAssertEqual(AssistantQueryScrubber.scrub(text), text)
    }
}

final class AssistantFallbackPlanTests: XCTestCase {
    func testPrefersModelAnswer() {
        let out = AssistantFallbackPlan.choose(modelAnswer: "  Ankara'dır.  ", webAnswer: "Web özeti")
        XCTAssertEqual(out, "Ankara'dır.")
    }

    func testUsesWebWhenModelHasNoAnswer() {
        XCTAssertEqual(AssistantFallbackPlan.choose(modelAnswer: nil, webAnswer: "Web özeti"), "Web özeti")
        XCTAssertEqual(AssistantFallbackPlan.choose(modelAnswer: "   ", webAnswer: "Web özeti"), "Web özeti")
    }

    func testHonestFallbackWhenNothingUsable() {
        XCTAssertEqual(AssistantFallbackPlan.choose(modelAnswer: nil, webAnswer: nil),
                       AssistantFallbackPlan.honestFallback)
    }

    func testRejectsOverlongAnswer() {
        let long = String(repeating: "a", count: AssistantFallbackPlan.maxAnswerLength + 1)
        XCTAssertFalse(AssistantFallbackPlan.isUsable(long))
        XCTAssertTrue(AssistantFallbackPlan.isUsable(String(repeating: "a", count: AssistantFallbackPlan.maxAnswerLength)))
    }

    func testDisabledWebSearchReturnsNothing() async {
        let result = await DisabledWebSearch().summary(for: "test")
        XCTAssertNil(result)
    }
}
