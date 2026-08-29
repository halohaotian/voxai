// StreamingTTSEngineTests.swift — VoxAI Streaming TTE Sentence Buffer Tests
// Phase 5b TDD: text chunks → sentence-buffered speech.

import Testing
import Foundation
@testable import VoxAI

@Suite("StreamingTTSEngine Tests")
struct StreamingTTSEngineTests {

    // MARK: - Single Sentence

    @Test("Single complete sentence flushes immediately")
    func testSingleCompleteSentence() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })

        engine.feed(delta: "Hello world.")

        #expect(spoken == ["Hello world."])
        #expect(engine.buffer.isEmpty)
    }

    @Test("Partial chunks accumulate until terminator")
    func testPartialAccumulation() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })

        engine.feed(delta: "Hello")
        #expect(spoken.isEmpty)

        engine.feed(delta: " world")
        #expect(spoken.isEmpty)

        engine.feed(delta: "!")
        #expect(spoken == ["Hello world!"])
        #expect(engine.buffer.isEmpty)
    }

    // MARK: - Multiple Sentences

    @Test("Multiple sentences in one chunk flush separately")
    func testMultipleSentencesOneChunk() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })

        engine.feed(delta: "Hi there. How are you? I'm fine!")

        #expect(spoken == ["Hi there.", "How are you?", "I'm fine!"])
        #expect(engine.buffer.isEmpty)
    }

    @Test("Multiple sentences across chunks flush incrementally")
    func testMultipleSentencesAcrossChunks() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })

        engine.feed(delta: "First sentence.")
        engine.feed(delta: " Second sentence.")
        engine.feed(delta: " Third.")

        #expect(spoken == ["First sentence.", "Second sentence.", "Third."])
    }

    // MARK: - Terminators

    @Test("Period terminator flushes")
    func testPeriodTerminator() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })
        engine.feed(delta: "Done.")
        #expect(spoken == ["Done."])
    }

    @Test("Exclamation terminator flushes")
    func testExclamationTerminator() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })
        engine.feed(delta: "Wow!")
        #expect(spoken == ["Wow!"])
    }

    @Test("Question mark terminator flushes")
    func testQuestionTerminator() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })
        engine.feed(delta: "Why?")
        #expect(spoken == ["Why?"])
    }

    @Test("Chinese period terminator flushes")
    func testChinesePeriodTerminator() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })
        engine.feed(delta: "你好。")
        #expect(spoken == ["你好。"])
    }

    @Test("Chinese exclamation terminator flushes")
    func testChineseExclamation() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })
        engine.feed(delta: "太好了！")
        #expect(spoken == ["太好了！"])
    }

    @Test("Newline terminator flushes")
    func testNewlineTerminator() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })
        engine.feed(delta: "Line one\nLine two")
        #expect(spoken == ["Line one"])
        #expect(engine.buffer == "Line two")
    }

    // MARK: - Flush Remainder

    @Test("Flush speaks remaining buffer without terminator")
    func testFlushRemainder() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })

        engine.feed(delta: "Hello world")  // no terminator
        #expect(spoken.isEmpty)

        engine.flush()
        #expect(spoken == ["Hello world"])
        #expect(engine.buffer.isEmpty)
    }

    @Test("Flush empty buffer is no-op")
    func testFlushEmpty() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })
        engine.flush()
        #expect(spoken.isEmpty)
    }

    @Test("Flush whitespace-only buffer is no-op")
    func testFlushWhitespaceOnly() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })
        engine.feed(delta: "   \n  ")
        engine.flush()
        #expect(spoken.isEmpty)
    }

    // MARK: - Cancel

    @Test("Cancel clears buffer without speaking")
    func testCancel() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })

        engine.feed(delta: "Hello")
        engine.cancel()

        #expect(spoken.isEmpty)
        #expect(engine.buffer.isEmpty)
    }

    @Test("Resume after cancel works cleanly")
    func testResumeAfterCancel() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })

        engine.feed(delta: "Hello")
        engine.cancel()

        engine.feed(delta: "World.")
        #expect(spoken == ["World."])
    }

    // MARK: - Whitespace Trimming

    @Test("Leading whitespace trimmed from spoken sentence")
    func testLeadingWhitespaceTrimmed() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })

        engine.feed(delta: "First.  Second.")

        #expect(spoken == ["First.", "Second."])
    }

    // MARK: - Empty Chunks

    @Test("Empty delta is no-op")
    func testEmptyDelta() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })

        engine.feed(delta: "")
        #expect(spoken.isEmpty)
        #expect(engine.buffer.isEmpty)
    }

    // MARK: - Real-World Streaming Simulation

    @Test("Realistic streaming response flushes correctly")
    func testRealisticStreaming() {
        var spoken: [String] = []
        let engine = StreamingTTSEngine(onSpeak: { spoken.append($0) })

        // Simulate chunks from an LLM response
        let chunks = [
            "Hello", "! ", "I'm ", "Nova", ". ",
            "Let me ", "help ", "you ", "with ", "that", ". ",
            "Here's ", "what I ", "think", "."
        ]
        for chunk in chunks {
            engine.feed(delta: chunk)
        }

        #expect(spoken == ["Hello!", "I'm Nova.", "Let me help you with that.", "Here's what I think."])
        #expect(engine.buffer.isEmpty)
    }
}
