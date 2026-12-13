import XCTest
@testable import ToqdasCore

final class DailySummaryDialogTests: XCTestCase {
    private let some = DailySummaryInput.Built(text: "08:00 kilitlendi", lineCount: 1)
    private let none = DailySummaryInput.Built(text: "", lineCount: 0)

    func testNoEventsSaysSoAndNeverInvents() {
        XCTAssertEqual(DailySummaryDialog.text(for: none, summary: "uydurma"), DailySummaryDialog.noEvents)
    }

    func testMissingModelAnswerIsHonest() {
        XCTAssertEqual(DailySummaryDialog.text(for: some, summary: nil), DailySummaryDialog.modelUnavailable)
        XCTAssertEqual(DailySummaryDialog.text(for: some, summary: "   \n"), DailySummaryDialog.modelUnavailable)
    }

    func testSummaryIsTrimmedAndCapped() {
        XCTAssertEqual(DailySummaryDialog.text(for: some, summary: "  Araç kilitlendi.\n"), "Araç kilitlendi.")
        let long = String(repeating: "a", count: 900)
        let out = DailySummaryDialog.text(for: some, summary: long)
        XCTAssertEqual(out.count, DailySummaryDialog.maxSpokenCharacters + 1)
        XCTAssertTrue(out.hasSuffix("…"))
    }
}
