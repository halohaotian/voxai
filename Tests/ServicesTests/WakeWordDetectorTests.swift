// WakeWordDetectorTests.swift — VoxAI Wake Word Detection Logic Tests
// Phase 5 TDD: text matching for "Hey VoxAI" / "VoxAI" wake phrase.

import Testing
import Foundation
@testable import VoxAI

@Suite("WakeWordDetector Tests")
struct WakeWordDetectorTests {

    // MARK: - Pure Matching

    @Test("matches 'hey voxai' exact lowercase")
    func testMatchExactLowercase() {
        let detector = WakeWordDetector()
        #expect(detector.matches("hey voxai"))
    }

    @Test("matches 'Hey VoxAI' mixed case")
    func testMatchMixedCase() {
        let detector = WakeWordDetector()
        #expect(detector.matches("Hey VoxAI"))
    }

    @Test("matches 'HEY VOXAI' uppercase")
    func testMatchUppercase() {
        let detector = WakeWordDetector()
        #expect(detector.matches("HEY VOXAI"))
    }

    @Test("matches 'voxai' alone (bare wake word)")
    func testMatchBareWord() {
        let detector = WakeWordDetector()
        #expect(detector.matches("voxai"))
    }

    @Test("matches as substring in longer phrase")
    func testMatchSubstring() {
        let detector = WakeWordDetector()
        #expect(detector.matches("hello hey voxai can you help me"))
        #expect(detector.matches("I love voxai it's great"))
    }

    @Test("does not match unrelated text")
    func testNoMatchUnrelated() {
        let detector = WakeWordDetector()
        #expect(!detector.matches("hello world"))
        #expect(!detector.matches("hey siri"))
        #expect(!detector.matches("ok google"))
        #expect(!detector.matches(""))
    }

    @Test("does not match partial word 'vox'")
    func testNoMatchPartial() {
        let detector = WakeWordDetector()
        #expect(!detector.matches("hey vox"))
        #expect(!detector.matches("vox"))
        #expect(!detector.matches("voxa"))
    }

    @Test("matches 'voxaiu' (contains voxai)")
    func testMatchContainingSubstring() {
        let detector = WakeWordDetector()
        #expect(detector.matches("voxaiu"))
    }

    @Test("whitespace-padded match")
    func testWhitespacePadded() {
        let detector = WakeWordDetector()
        #expect(detector.matches("  hey voxai  "))
        #expect(detector.matches("\they voxai\n"))
    }

    // MARK: - Process Flow

    @Test("process fires onWake when wake word detected")
    func testProcessFiresCallback() {
        var fired = false
        var detector = WakeWordDetector()
        detector.onWake = { fired = true }

        detector.process(text: "Hey VoxAI, what time is it?")

        #expect(fired)
        #expect(detector.hasFired)
    }

    @Test("process does not fire without wake word")
    func testProcessNoFireWithoutWake() {
        var fired = false
        var detector = WakeWordDetector()
        detector.onWake = { fired = true }

        detector.process(text: "hello there")

        #expect(!fired)
        #expect(!detector.hasFired)
    }

    @Test("process fires only once until reset")
    func testProcessFiresOnceUntilReset() {
        var fireCount = 0
        var detector = WakeWordDetector()
        detector.onWake = { fireCount += 1 }

        detector.process(text: "hey voxai")
        detector.process(text: "hey voxai again")
        detector.process(text: "voxai")

        #expect(fireCount == 1)

        detector.reset()
        detector.process(text: "hey voxai")

        #expect(fireCount == 2)
    }

    @Test("process on streaming chunks accumulates correctly")
    func testProcessStreamingChunks() {
        var fired = false
        var detector = WakeWordDetector()
        detector.onWake = { fired = true }

        // Simulate SFSpeechRecognizer partial results: "hey" → "hey vox" → "hey voxai"
        detector.process(text: "hey")
        #expect(!fired)

        detector.process(text: "hey vox")
        #expect(!fired)

        detector.process(text: "hey voxai")
        #expect(fired)
    }

    @Test("process on latest-only streaming style still detects")
    func testProcessLatestOnlyStreaming() {
        var fired = false
        var detector = WakeWordDetector()
        detector.onWake = { fired = true }

        // Simulate streaming where each partial REPLACES the previous (most common SFSpeech style)
        detector.process(text: "hello")
        detector.process(text: "hello hey")
        detector.process(text: "hello hey vox")
        detector.process(text: "hello hey voxai")

        #expect(fired)
    }

    // MARK: - Custom Wake Word

    @Test("custom wake word 'computer' matches")
    func testCustomWakeWord() {
        let detector = WakeWordDetector(wakeWord: "Computer")
        #expect(detector.matches("hey computer"))
        #expect(detector.matches("computer, start up"))
        #expect(!detector.matches("hey voxai"))
    }

    @Test("custom multi-word wake word matches")
    func testCustomMultiWordWakeWord() {
        let detector = WakeWordDetector(wakeWord: "OK VoxAI")
        #expect(detector.matches("OK VoxAI"))
        #expect(detector.matches("ok voxai please"))
        #expect(!detector.matches("voxai"))  // "OK" required
    }
}
