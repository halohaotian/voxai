// SilenceDetector.swift — VoxAI Pause Detection State Machine
// Phase 3: feeds RMS audio levels and fires onSilence after sustained quiet.

import Foundation

/// Pause detection state machine — now a @MainActor class for clean SwiftUI integration.
///
/// Feed RMS samples via `feed(rms:now:)`. When RMS stays at or below
/// `threshold` for at least `requiredDuration` seconds (continuously),
/// `onSilence` fires exactly once. Loud samples reset the accumulation.
/// Call `reset()` to clear state for a new listening session.
@MainActor
final class SilenceDetector {

    /// RMS at or below this counts as silence.
    var threshold: Float = 0.05

    /// Seconds of continuous silence required to fire onSilence.
    var requiredDuration: TimeInterval = 1.5

    /// Fires once when silence duration is reached. Reset() re-arms.
    var onSilence: (() -> Void)?

    // MARK: - State

    /// Whether onSilence has already fired in the current silence phase.
    private(set) var hasFired: Bool = false

    /// Timestamp of the first silent sample in the current run, if any.
    private(set) var silenceStart: Date?

    // MARK: - Init

    init(threshold: Float = 0.05, requiredDuration: TimeInterval = 1.5) {
        self.threshold = threshold
        self.requiredDuration = requiredDuration
    }

    // MARK: - Feed

    /// Process one RMS sample.
    /// - Parameters:
    ///   - rms: Audio RMS level, normalized [0, 1].
    ///   - now: Timestamp of this sample (default `Date()`). Inject in tests for determinism.
    func feed(rms: Float, now: Date = Date()) {
        // Already fired in this silence phase — wait for reset before firing again.
        if hasFired { return }

        if rms <= threshold {
            // Begin or extend silence window
            if silenceStart == nil {
                silenceStart = now
            }

            // Check duration
            if let start = silenceStart,
               now.timeIntervalSince(start) >= requiredDuration {
                hasFired = true
                onSilence?()
            }
        } else {
            // Loud sample breaks silence
            silenceStart = nil
        }
    }

    /// Reset state for a new listening session.
    func reset() {
        silenceStart = nil
        hasFired = false
    }
}
