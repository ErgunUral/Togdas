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

    func testUnderglowPulsesOnLockAndWelcomesOnUnlock() {
        XCTAssertEqual(LockEffect.frame(.lock, at: 0.1).underglow, 1)
        XCTAssertEqual(LockEffect.frame(.lock, at: 0.5).underglow, 0.35)
        XCTAssertEqual(LockEffect.frame(.lock, at: 2.3).underglow, 0, accuracy: 0.05)
        XCTAssertEqual(LockEffect.frame(.unlock, at: 0.2).underglow, 0.5, accuracy: 0.01)
        XCTAssertEqual(LockEffect.frame(.unlock, at: 1.0).underglow, 1)
        XCTAssertEqual(LockEffect.frame(.unlock, at: 5).underglow, 0)
        XCTAssertEqual(LockEffect.resting(locked: true).underglow, 0)
        XCTAssertEqual(LockEffect.frame(.lock, at: 0.5, reduceMotion: true).underglow, 0.6)
    }

    func testHeadlightsOnWhenUnlockedOffWhenLocked() {
        XCTAssertEqual(LockEffect.frame(.unlock, at: 0.2).headlights, 0, "dörtlü sırasında far yanmaz")
        XCTAssertEqual(LockEffect.frame(.unlock, at: 1.0).headlights, 1)
        XCTAssertEqual(LockEffect.frame(.unlock, at: 1.55).headlights, 1, "efekt sonuna kadar açık")
        XCTAssertEqual(LockEffect.frame(.lock, at: 0.2).headlights, 1, "açık farlar")
        XCTAssertEqual(LockEffect.frame(.lock, at: 2.0).headlights, 0, "kilitlenince söner")
        XCTAssertEqual(LockEffect.resting(locked: false).headlights, 0)
    }

    func testTrunkOpensAndClosesWithoutTouchingMirrorsOrHorn() {
        XCTAssertEqual(LockEffect.frame(.trunkOpen, at: 0.1).trunkOpen, 0)
        XCTAssertEqual(LockEffect.frame(.trunkOpen, at: 2.0).trunkOpen, 1)
        XCTAssertEqual(LockEffect.frame(.trunkClose, at: 0.1).trunkOpen, 1)
        XCTAssertEqual(LockEffect.frame(.trunkClose, at: 2.0).trunkOpen, 0)
        XCTAssertFalse(LockEffect.frame(.trunkOpen, at: 1).affectsMirrors)
        XCTAssertTrue(LockEffect.frame(.lock, at: 1).affectsMirrors)
        XCTAssertFalse(LockEffect.honks(.trunkOpen))
        XCTAssertNil(LockEffect.frame(.trunkOpen, at: 0.1).hornWave)
        XCTAssertTrue(LockEffect.frame(.trunkOpen, at: 0.1).hazards, "tek yanıp sönme")
        XCTAssertFalse(LockEffect.frame(.trunkOpen, at: 0.6).hazards)
        XCTAssertEqual(LockEffect.frame(.trunkOpen, at: 1.0).underglow, 1)
        let blue = LockEffect.tint(.trunkOpen)
        XCTAssertGreaterThan(blue.blue, blue.red)
        XCTAssertEqual(LockEffect.frame(.trunkOpen, at: 1.0).headlights, 0)
    }

    func testTrunkDecider() {
        var d = LockEffectDecider()
        let t0 = Date(timeIntervalSince1970: 1_000)
        XCTAssertNil(d.observeTrunk(open: false, at: t0))
        XCTAssertEqual(d.observeTrunk(open: true, at: t0 + 10), .trunkOpen)
        XCTAssertEqual(d.observeTrunk(open: false, at: t0 + 40), .trunkClose)
        XCTAssertNil(d.observeTrunk(open: false, at: t0 + 50))
    }

    func testLockIsRedUnlockIsGreen() {
        let lock = LockEffect.tint(.lock), unlock = LockEffect.tint(.unlock)
        XCTAssertGreaterThan(lock.red, lock.green)
        XCTAssertGreaterThan(unlock.green, unlock.red)
        // Sinyaller her iki yönde turuncu kalır.
        XCTAssertEqual(LockEffect.signalTint, LockEffect.Tint(red: 1.0, green: 0.62, blue: 0.1))
        XCTAssertNotEqual(LockEffect.signalTint, lock)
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

final class LockEffectDeciderTests: XCTestCase {
    let t0 = Date(timeIntervalSince1970: 1_000_000)

    func testFirstReadingAndUnchangedStateDoNotPlay() {
        var d = LockEffectDecider()
        XCTAssertNil(d.observe(locked: true, at: t0), "ilk okuma değişiklik değildir")
        XCTAssertNil(d.observe(locked: true, at: t0 + 30), "zaten kilitli: efekt yok")
        XCTAssertNil(d.observe(locked: nil, at: t0 + 40), "bilinmeyen durum yok sayılır")
        XCTAssertEqual(d.lastLocked, true)
    }

    func testRealTransitionsPlayMatchingEffect() {
        var d = LockEffectDecider()
        _ = d.observe(locked: true, at: t0)
        XCTAssertEqual(d.observe(locked: false, at: t0 + 20), .unlock)
        XCTAssertEqual(d.observe(locked: true, at: t0 + 50), .lock)
    }

    func testChangeAfterLongGapIsNotPresentedAsNow() {
        var d = LockEffectDecider()
        _ = d.observe(locked: false, at: t0)
        XCTAssertNil(d.observe(locked: true, at: t0 + 3_600), "saatler sonra ilk okuma: sessiz güncelle")
        XCTAssertEqual(d.observe(locked: false, at: t0 + 3_630), .unlock)
    }

    func testOutOfOrderReadingIgnored() {
        var d = LockEffectDecider()
        _ = d.observe(locked: true, at: t0 + 100)
        XCTAssertNil(d.observe(locked: false, at: t0))
    }

    func testPendingWindowAndAgeText() {
        XCTAssertTrue(LockEffectPending.playable(occurredAt: t0, now: t0 + 90))
        XCTAssertFalse(LockEffectPending.playable(occurredAt: t0, now: t0 + 200))
        XCTAssertNil(LockEffectPending.ageText(occurredAt: t0, now: t0 + 3))
        XCTAssertEqual(LockEffectPending.ageText(occurredAt: t0, now: t0 + 25), "25 sn önce")
        XCTAssertEqual(LockEffectPending.ageText(occurredAt: t0, now: t0 + 95), "1 dk önce")
    }
}
