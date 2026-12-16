import XCTest
@testable import ToqdasCore

final class VoiceEndpointTests: XCTestCase {
    private let t0 = Date(timeIntervalSince1970: 1_800_000_000)

    func testStopsShortlyAfterSpeechEnds() {
        XCTAssertFalse(VoiceEndpoint.shouldStop(startedAt: t0, firstVoice: t0.addingTimeInterval(0.5),
                                                lastVoice: t0.addingTimeInterval(2), now: t0.addingTimeInterval(2.8)))
        XCTAssertTrue(VoiceEndpoint.shouldStop(startedAt: t0, firstVoice: t0.addingTimeInterval(0.5),
                                               lastVoice: t0.addingTimeInterval(2), now: t0.addingTimeInterval(3.3)))
    }

    func testStopsWhenNoSpeechForLong() {
        XCTAssertFalse(VoiceEndpoint.shouldStop(startedAt: t0, firstVoice: nil, lastVoice: nil,
                                                now: t0.addingTimeInterval(5)))
        XCTAssertTrue(VoiceEndpoint.shouldStop(startedAt: t0, firstVoice: nil, lastVoice: nil,
                                               now: t0.addingTimeInterval(6)))
    }
}
