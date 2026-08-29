// WakeWordDetector.swift — VoxAI Wake Word Detection
// Phase 5: matches "Hey VoxAI" (or custom phrase) in streaming transcription text.

import Foundation

/// Pure value-type wake-word matcher.
///
/// Default wake phrase is "VoxAI" — matches any text containing the phrase
/// (case-insensitive, with loose space/hyphen tolerance so "vox ai" / "vox-ai"
/// also match). Custom wake words match only the configured phrase.
/// Process streaming partial results via `process(text:)`; once a match fires,
/// the detector latches until `reset()` is called.
struct WakeWordDetector {

    /// Wake phrase (any case). Matched as a case-insensitive substring with
    /// space/hyphen-tolerant fallback.
    var wakeWord: String = "VoxAI"

    /// Fires once per match cycle (until reset).
    var onWake: (() -> Void)?

    /// Latched state — true after firing, cleared by reset().
    private(set) var hasFired: Bool = false

    // MARK: - Init

    init(wakeWord: String = "VoxAI") {
        self.wakeWord = wakeWord
    }

    // MARK: - Pure Matching

    /// Returns true if `text` contains the wake phrase.
    /// Case-insensitive, substring match with loose spacing/punctuation tolerance
    /// so "vox ai", "vox-ai", "voxai" all match the default "VoxAI".
    func matches(_ text: String) -> Bool {
        let normalized = text.lowercased()
        let wakeNorm = wakeWord.lowercased()

        // Direct substring match (handles "voxai" within "hey voxai" too).
        if normalized.contains(wakeNorm) {
            return true
        }

        // Loose match: strip spaces and hyphens from both sides so phonetic
        // variations like "vox ai" / "vox-ai" still match "voxai".
        let compactWake = wakeNorm.replacingOccurrences(of: " ", with: "")
                                   .replacingOccurrences(of: "-", with: "")
        let compactText = normalized.replacingOccurrences(of: " ", with: "")
                                    .replacingOccurrences(of: "-", with: "")
        if !compactWake.isEmpty && compactText.contains(compactWake) {
            return true
        }

        return false
    }

    // MARK: - Streaming Process

    /// Process a transcription chunk (latest partial from SFSpeechRecognizer).
    /// Fires `onWake` once per match cycle if the wake word is detected.
    mutating func process(text: String) {
        guard !hasFired else { return }
        guard matches(text) else { return }
        hasFired = true
        onWake?()
    }

    /// Clear latched state for a new listening cycle.
    mutating func reset() {
        hasFired = false
    }
}
