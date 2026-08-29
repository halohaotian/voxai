// SilenceDetectorTests.swift — VoxAI SilenceDetector Pure Logic Tests
// Phase 3 TDD: state machine for pause detection.

import Testing
import Foundation
@testable import VoxAI

@MainActor
@Suite("SilenceDetector Tests")
struct SilenceDetectorTests {

    // MARK: - Initial State

    @Test("SilenceDetector default values")
    func testDefaults() {
        let detector = SilenceDetector()
        #expect(detector.threshold == 0.05)
        #expect(detector.requiredDuration == 1.5)
        #expect(!detector.hasFired)
    }

    @Test("SilenceDetector custom config")
    func testCustomConfig() {
        let detector = SilenceDetector(threshold: 0.1, requiredDuration: 2.5)
        #expect(detector.threshold == 0.1)
        #expect(detector.requiredDuration == 2.5)
    }

    // MARK: - Loud Signal — No Fire

    @Test("Loud signal does not fire onSilence")
    func testLoudNoFire() {
        let fired = LockedBox<Bool>(false)
        let detector = SilenceDetector(threshold: 0.05, requiredDuration: 1.0)
        detector.onSilence = { fired.value = true }

        // Simulate 2 seconds of loud audio at 60Hz
        var now = Date()
        for _ in 0..<120 {
            detector.feed(rms: 0.5, now: now)
            now = now.addingTimeInterval(1.0 / 60.0)
        }

        #expect(!fired.value)
        #expect(!detector.hasFired)
    }

    // MARK: - Silent Signal — Fire After Duration

    @Test("Silent signal fires onSilence after requiredDuration")
    func testSilentFiresAfterDuration() {
        let fired = LockedBox<Bool>(false)
        let detector = SilenceDetector(threshold: 0.05, requiredDuration: 1.0)
        detector.onSilence = { fired.value = true }

        // Simulate 1.5 seconds of silence at 60Hz
        var now = Date()
        for _ in 0..<90 {  // 1.5s at 60Hz
            detector.feed(rms: 0.01, now: now)
            now = now.addingTimeInterval(1.0 / 60.0)
        }

        #expect(fired.value)
        #expect(detector.hasFired)
    }

    @Test("Silent signal just under duration does not fire")
    func testSilentUnderDurationNoFire() {
        let fired = LockedBox<Bool>(false)
        let detector = SilenceDetector(threshold: 0.05, requiredDuration: 1.0)
        detector.onSilence = { fired.value = true }

        // Simulate 0.9 seconds of silence — just under 1.0s threshold
        var now = Date()
        for _ in 0..<54 {  // 0.9s at 60Hz
            detector.feed(rms: 0.01, now: now)
            now = now.addingTimeInterval(1.0 / 60.0)
        }

        #expect(!fired.value)
    }

    // MARK: - Interruption Resets

    @Test("Loud interruption during silence resets timer")
    func testInterruptionResets() {
        let fired = LockedBox<Bool>(false)
        let detector = SilenceDetector(threshold: 0.05, requiredDuration: 1.0)
        detector.onSilence = { fired.value = true }

        // 0.8s of silence
        var now = Date()
        for _ in 0..<48 {  // 0.8s at 60Hz
            detector.feed(rms: 0.01, now: now)
            now = now.addingTimeInterval(1.0 / 60.0)
        }

        // Loud interruption
        detector.feed(rms: 0.5, now: now)
        now = now.addingTimeInterval(1.0 / 60.0)

        // Another 0.8s of silence — not enough cumulative
        for _ in 0..<48 {
            detector.feed(rms: 0.01, now: now)
            now = now.addingTimeInterval(1.0 / 60.0)
        }

        #expect(!fired.value)
    }

    @Test("Loud interruption then full silence fires")
    func testInterruptionThenFullSilence() {
        let fired = LockedBox<Bool>(false)
        let detector = SilenceDetector(threshold: 0.05, requiredDuration: 1.0)
        detector.onSilence = { fired.value = true }

        var now = Date()

        // Initial loud burst
        for _ in 0..<10 {
            detector.feed(rms: 0.5, now: now)
            now = now.addingTimeInterval(1.0 / 60.0)
        }

        // Then 1.5s of silence
        for _ in 0..<90 {
            detector.feed(rms: 0.01, now: now)
            now = now.addingTimeInterval(1.0 / 60.0)
        }

        #expect(fired.value)
    }

    // MARK: - Threshold Boundary

    @Test("RMS exactly at threshold counts as silence")
    func testThresholdBoundarySilence() {
        let fired = LockedBox<Bool>(false)
        let detector = SilenceDetector(threshold: 0.05, requiredDuration: 0.5)
        detector.onSilence = { fired.value = true }

        var now = Date()
        for _ in 0..<60 {  // 1.0s at 60Hz, rms = threshold exactly
            detector.feed(rms: 0.05, now: now)
            now = now.addingTimeInterval(1.0 / 60.0)
        }

        #expect(fired.value)
    }

    @Test("RMS just above threshold does not count as silence")
    func testAboveThresholdNotSilence() {
        let fired = LockedBox<Bool>(false)
        let detector = SilenceDetector(threshold: 0.05, requiredDuration: 0.5)
        detector.onSilence = { fired.value = true }

        var now = Date()
        for _ in 0..<60 {  // 1.0s, rms slightly above threshold
            detector.feed(rms: 0.06, now: now)
            now = now.addingTimeInterval(1.0 / 60.0)
        }

        #expect(!fired.value)
    }

    // MARK: - Reset

    @Test("reset clears fired state and silence timer")
    func testReset() {
        let fired = LockedBox<Bool>(false)
        let detector = SilenceDetector(threshold: 0.05, requiredDuration: 0.5)
        detector.onSilence = { fired.value = true }

        var now = Date()
        for _ in 0..<60 {  // 1.0s of silence → fires
            detector.feed(rms: 0.01, now: now)
            now = now.addingTimeInterval(1.0 / 60.0)
        }

        #expect(fired.value)
        #expect(detector.hasFired)

        detector.reset()
        #expect(!detector.hasFired)

        // After reset, silence should be able to fire again
        fired.value = false
        for _ in 0..<60 {
            detector.feed(rms: 0.01, now: now)
            now = now.addingTimeInterval(1.0 / 60.0)
        }

        #expect(fired.value)
    }

    // MARK: - Fires Only Once Per Silence

    @Test("Does not fire repeatedly for continuous silence")
    func testFiresOnlyOnce() {
        let fireCount = LockedBox<Int>(0)
        let detector = SilenceDetector(threshold: 0.05, requiredDuration: 0.5)
        detector.onSilence = { fireCount.value += 1 }

        var now = Date()
        // 3.0 seconds of continuous silence — should fire exactly once
        for _ in 0..<180 {
            detector.feed(rms: 0.01, now: now)
            now = now.addingTimeInterval(1.0 / 60.0)
        }

        #expect(fireCount.value == 1)
    }
}

/// Simple thread-safe wrapper for capturing mutation inside closures in tests.
private final class LockedBox<T> {
    private let lock = NSLock()
    private var _value: T
    init(_ value: T) { _value = value }
    var value: T {
        get { lock.lock(); defer { lock.unlock() }; return _value }
        set { lock.lock(); _value = newValue; lock.unlock() }
    }
}
