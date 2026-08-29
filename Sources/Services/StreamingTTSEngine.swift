// StreamingTTSEngine.swift — VoxAI Streaming Text-to-Speech Sentence Buffer
// Phase 5b: feeds LLM text chunks and flushes sentence-by-sentence to TTS.
// Enables voice to play in parallel with text streaming (ChatGPT Voice pattern).

import Foundation

/// Sentence-buffered streaming TTS controller.
///
/// Accumulates incoming text chunks in `buffer`. Whenever a sentence terminator
/// is encountered, the complete sentence is emitted via `onSpeak` and removed
/// from the buffer. Caller is responsible for actually speaking the text
/// (typically via AVSpeechSynthesizer, which natively queues utterances).
///
/// Supports terminators: `. ! ? 。 ！ ？ \n`
final class StreamingTTSEngine {

    /// Called whenever a complete sentence is ready to speak.
    var onSpeak: ((String) -> Void)?

    /// Internal accumulator for text not yet flushed.
    private(set) var buffer: String = ""

    /// Sentence terminators (Western + Chinese).
    static let terminators: Set<Character> = [".", "!", "?", "。", "！", "？", "\n"]

    init(onSpeak: ((String) -> Void)? = nil) {
        self.onSpeak = onSpeak
    }

    // MARK: - Feed

    /// Append a text chunk (delta) from the LLM stream.
    /// Flushes any complete sentences immediately.
    func feed(delta: String) {
        guard !delta.isEmpty else { return }
        buffer += delta
        flushReadySentences()
    }

    /// Speak any remaining buffer (call when LLM stream ends).
    func flush() {
        let trimmed = buffer.trimmingCharacters(in: .whitespacesAndNewlines)
        buffer = ""
        guard !trimmed.isEmpty else { return }
        onSpeak?(trimmed)
    }

    /// Cancel: clear buffer without speaking (caller should also stop synthesizer).
    func cancel() {
        buffer = ""
    }

    // MARK: - Internal

    /// Flush complete sentences from the buffer.
    /// A "complete sentence" ends at the next terminator character.
    /// Blockquote lines (reasoning/thinking content emitted as `> ...`) are
    /// stripped before speech so the user only hears the final answer.
    private func flushReadySentences() {
        while let idx = buffer.firstIndex(where: { StreamingTTSEngine.terminators.contains($0) }) {
            // Include the terminator in the spoken text (better prosody)
            let end = buffer.index(after: idx)
            let raw = String(buffer[..<end])
            buffer = String(buffer[end...])

            // Strip blockquote markers and skip if only blockquote content remains.
            let cleaned = Self.stripBlockquote(raw)
            let trimmed = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            onSpeak?(trimmed)
        }
    }

    /// Remove blockquote lines (`> ...`) from text. Returns the joined non-blockquote lines.
    /// Used to prevent TTS from reading reasoning/thinking content surfaced as blockquotes.
    static func stripBlockquote(_ text: String) -> String {
        let lines = text.split(omittingEmptySubsequences: false, whereSeparator: { $0 == "\n" })
        let kept = lines.filter { line in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            // Drop blockquote markers and the literal ">" the model emits as punctuation
            return !trimmed.hasPrefix(">")
        }
        return kept.joined(separator: " ")
    }
}
