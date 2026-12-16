import XCTest
@testable import ToqdasCore

final class ToggyReactionTests: XCTestCase {
    func testUncertainAnswerShowsConfusion() {
        XCTAssertEqual(ToggyReactionPicker.reaction(forAnswer: "Bunu anlayamadım. Örnek: \"şarjı kaç\"."), .confused)
        XCTAssertEqual(ToggyReactionPicker.reaction(forAnswer: "Bu konuda güvenilir bir cevabım yok."), .confused)
    }

    func testNegativeResultShowsSadness() {
        XCTAssertEqual(ToggyReactionPicker.reaction(forAnswer: "Araç bağlantısı bulunamadı."), .sad)
    }

    func testWarningShowsAttention() {
        XCTAssertEqual(ToggyReactionPicker.reaction(forAnswer: "Dikkat: 12 V akü %25'in altında."), .attentive)
    }

    func testConfirmationShowsHappiness() {
        XCTAssertEqual(ToggyReactionPicker.reaction(forAnswer: "Kilit komutu doğrulandı."), .happy)
    }

    func testNeutralAnswerHasNoReaction() {
        XCTAssertNil(ToggyReactionPicker.reaction(forAnswer: "Şarj yüzde 68, menzil 243 km."))
    }

    func testNegativeBeatsConfirmationOrder() {
        // Sıra: belirsizlik > olumsuz > uyarı > onay.
        XCTAssertEqual(ToggyReactionPicker.reaction(forAnswer: "Tamam ama veri yok"), .sad)
    }

    func testEveryReactionHoldsLongEnoughToBeSeen() {
        for reaction in ToggyReaction.allCases {
            XCTAssertGreaterThanOrEqual(reaction.holdSeconds, 1.5)
        }
    }
}
