import XCTest
@testable import ToqdasCore

final class ToggyMoodTests: XCTestCase {
    func testSpeakingWinsOverEverything() {
        XCTAssertEqual(ToggyStateMapper.mood(isListening: true, isThinking: true, isSpeaking: true), .speaking)
    }

    func testThinkingBeforeListening() {
        XCTAssertEqual(ToggyStateMapper.mood(isListening: true, isThinking: true, isSpeaking: false), .thinking)
    }

    func testListeningAndIdle() {
        XCTAssertEqual(ToggyStateMapper.mood(isListening: true, isThinking: false, isSpeaking: false), .listening)
        XCTAssertEqual(ToggyStateMapper.mood(isListening: false, isThinking: false, isSpeaking: false), .idle)
    }

    func testStatusTextIsNamed() {
        XCTAssertTrue(ToggyMood.thinking.statusText.contains("düşünüyor"))
    }
}
