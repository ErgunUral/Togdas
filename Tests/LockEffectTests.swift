import XCTest
@testable import ToqdasCore

final class LockEffectTests: XCTestCase {
    func testOnlyVerifiedEventsTriggerEffect() {
        XCTAssertEqual(LockEffect.kind(forEvent: "Kapılar kilitli; araç durumuyla doğrulandı."), .lock)
        XCTAssertEqual(LockEffect.kind(forEvent: "Kapı kilitleri açık; araç durumuyla doğrulandı."), .unlock)
        XCTAssertEqual(LockEffect.kind(forEvent: "Kapılar kilitli; kopmadan sonra gelen araç durumuyla doğrulandı."), .lock)
        XCTAssertNil(LockEffect.kind(forEvent: "Kilitle komutu araca ulaştı; durum doğrulanıyor."))
        XCTAssertNil(LockEffect.kind(forEvent: "Kapılar kilitli; kilit değişikliği doğrulanamadı."))
        XCTAssertNil(LockEffect.kind(forEvent: ""))
    }

    func testLockBlinksTwiceFoldsMirrorsAndHonks() {
        let samples = stride(from: 0.0, to: 2.4, by: 0.05).map { LockEffect.frame(.lock, at: $0) }
        var blinks = 0
        var previous = false
        for frame in samples {
            if frame.hazards && !previous { blinks += 1 }
            previous = frame.hazards
        }
        XCTAssertEqual(blinks, 2)
        XCTAssertEqual(LockEffect.frame(.lock, at: 0).mirrorFold, 0)
        XCTAssertEqual(LockEffect.frame(.lock, at: 1.0).mirrorFold, 1)
        XCTAssertNotNil(LockEffect.frame(.lock, at: LockEffect.hornAt).hornWave)
        XCTAssertTrue(LockEffect.honks(.lock))
        XCTAssertTrue(LockEffect.frame(.lock, at: 1.2).showsFinalIcon)
    }

    func testUnlockBlinksOnceOpensMirrorsNoHorn() {
        let samples = stride(from: 0.0, to: 1.6, by: 0.05).map { LockEffect.frame(.unlock, at: $0) }
        var blinks = 0
        var previous = false
        for frame in samples {
            if frame.hazards && !previous { blinks += 1 }
            previous = frame.hazards
        }
        XCTAssertEqual(blinks, 1)
        XCTAssertTrue(samples.allSatisfy { $0.hornWave == nil })
        XCTAssertFalse(LockEffect.honks(.unlock))
        XCTAssertEqual(LockEffect.frame(.unlock, at: 0).mirrorFold, 1)
        XCTAssertEqual(LockEffect.frame(.unlock, at: 1.0).mirrorFold, 0)
    }

    func testReduceMotionHasNoBlinkingOrWave() {
        let samples = stride(from: 0.0, to: 1.2, by: 0.05).map { LockEffect.frame(.lock, at: $0, reduceMotion: true) }
        var transitions = 0
        for (a, b) in zip(samples, samples.dropFirst()) where a.hazards != b.hazards { transitions += 1 }
        XCTAssertEqual(transitions, 1, "dörtlü bir kez yanar ve söner; yanıp sönmez")
        XCTAssertTrue(samples.allSatisfy { $0.hornWave == nil && $0.mirrorFold == 1 })
    }

    func testRestingAndEndStates() {
        XCTAssertEqual(LockEffect.resting(locked: true).mirrorFold, 1)
        XCTAssertEqual(LockEffect.resting(locked: false).mirrorFold, 0)
        XCTAssertEqual(LockEffect.resting(locked: nil).mirrorFold, 0)
        let end = LockEffect.frame(.lock, at: 5)
        XCTAssertFalse(end.hazards)
        XCTAssertNil(end.hornWave)
    }
}
