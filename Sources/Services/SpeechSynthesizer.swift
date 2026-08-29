import Foundation
import AVFoundation
import os

private let ttsLog = Logger(subsystem: "com.tenx.voxai", category: "SpeechSynthesizer")

/// 语音合成状态。
enum SpeechState: Sendable {
    case idle
    case speaking
    case paused
    case finished
}

/// 语音合成器 — 封装 AVSpeechSynthesizer。
/// 支持 speak / stop / 状态流。
final class SpeechSynthesizer: NSObject, ObservableObject, AVSpeechSynthesizerDelegate, @unchecked Sendable {

    /// 当前状态（@Published 供 UI 直接绑定）。
    @Published private(set) var state: SpeechState = .idle

    /// 是否正在朗读。
    var isSpeaking: Bool {
        synthesizer.isSpeaking
    }

    private let synthesizer = AVSpeechSynthesizer()
    private var continuation: CheckedContinuation<Void, Never>?
    /// Tracks the last enqueued text to suppress duplicate consecutive enqueues
    /// (defensive against streaming edge cases that cause stuttering).
    private var lastEnqueuedText: String?

    // MARK: - Init

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    // MARK: - Speak

    /// 朗读文本。
    /// - Parameters:
    ///   - text: 要朗读的内容
    ///   - voiceID: AVSpeechSynthesisVoice identifier（nil 使用默认语音）
    ///   - language: BCP 47 语言代码
    func speak(text: String, voiceID: String, language: String) async {
        // 配置音频会话 — 强制扬声器输出，避免被前面的 .playAndRecord 路由到听筒。
        Self.activatePlaybackSession()

        // 如果当前正在朗读，先停止
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
            continuation?.resume()
            continuation = nil
        }

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = Self.resolveVoice(voiceID: voiceID, language: language)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        utterance.pitchMultiplier = 1.0

        await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
            self.continuation = cont
            self.synthesizer.speak(utterance)
        }
    }

    /// Phase 5b: 将一句话加入 TTS 队列（非阻塞）。
    /// 用于流式 TTS —— AVSpeechSynthesizer 原生按 FIFO 队列依次播放多个 utterance。
    /// 不会停止当前正在朗读的内容。
    /// - Parameters:
    ///   - text: 要朗读的句子
    ///   - voiceID: AVSpeechSynthesisVoice identifier
    ///   - language: BCP 47 语言代码
    func enqueue(text: String, voiceID: String, language: String) {
        // Suppress duplicate consecutive enqueues — defensive against streaming
        // edge cases that could otherwise cause the same sentence to play twice.
        if text == lastEnqueuedText { return }
        lastEnqueuedText = text

        // Always (re)configure playback session before queuing. The wake word listener
        // and voice recognizer both leave the session in `.playAndRecord`, which routes
        // audio to the receiver (earpiece) — silently killing TTS output unless we
        // explicitly switch back to playback + speaker.
        Self.activatePlaybackSession()

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = Self.resolveVoice(voiceID: voiceID, language: language)
        // Slightly above default rate — reduces perceived gaps between short utterances
        // (default can sound choppy in FIFO streaming mode).
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 1.08
        utterance.pitchMultiplier = 1.0
        synthesizer.speak(utterance)
    }

    /// Configure the shared audio session for TTS playback and force routing to
    /// the loudspeaker. Calling this is idempotent and safe before every utterance.
    private static func activatePlaybackSession() {
        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.playback, mode: .voicePrompt, options: [.duckOthers])
            try audioSession.setActive(true, options: [])
            // Explicitly route to speaker — overrides any prior .playAndRecord routing
            // that would otherwise send audio to the receiver.
            try audioSession.overrideOutputAudioPort(.speaker)
        } catch {
            // Best-effort: even if config fails, AVSpeechSynthesizer may still emit.
        }
    }

    /// Resolve a voice through a cascade that guarantees an English voice on
    /// Chinese-locale devices. Without this, when `voiceID` (e.g.
    /// "com.apple.voice.premium.en-US.Samantha") is not downloaded on the device,
    /// `AVSpeechSynthesisVoice(identifier:)` returns nil — and
    /// `AVSpeechSynthesisVoice(language: "en-US")` may ALSO return nil when no
    /// English voice is installed, leaving utterance.voice = nil and causing
    /// AVSpeechSynthesizer to use the system default (Chinese on a zh-* device).
    /// That makes English replies read aloud in a Chinese voice.
    ///
    /// Cascade order:
    /// 1. Exact identifier match (preferred premium/enhanced voice if installed)
    /// 2. Exact BCP-47 language match (any installed voice for that locale)
    /// 3. Language-prefix match (e.g. "en" → first en-* voice available)
    /// 4. System default (logs warning so we can diagnose)
    private static func resolveVoice(voiceID: String, language: String) -> AVSpeechSynthesisVoice? {
        // 1. Exact identifier
        if let v = AVSpeechSynthesisVoice(identifier: voiceID) {
            return v
        }
        ttsLog.info("voiceID '\(voiceID)' not installed — falling back to language match")

        // 2. Exact language
        if let v = AVSpeechSynthesisVoice(language: language) {
            return v
        }
        ttsLog.info("no voice for language '\(language)' — falling back to prefix match")

        // 3. Language-prefix match (e.g. "en-US" → first "en-*" voice)
        let prefix = language.split(separator: "-").first.map(String.init) ?? language
        let installed = AVSpeechSynthesisVoice.speechVoices()
        if let v = installed.first(where: { $0.language.hasPrefix(prefix) }) {
            ttsLog.info("prefix match: using '\(v.identifier)' (\(v.language))")
            return v
        }

        // 4. Final fallback — system default. Log so we can see this in Console.app.
        ttsLog.error("no TTS voice available for '\(language)' / prefix '\(prefix)' — using system default (may be wrong language)")
        return nil
    }

    /// 停止当前朗读。
    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }

    // MARK: - AVSpeechSynthesizerDelegate

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.state = .speaking
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.state = .finished
        }
        continuation?.resume()
        continuation = nil
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didPause utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.state = .paused
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didContinue utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.state = .speaking
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.state = .idle
        }
        continuation?.resume()
        continuation = nil
    }
}
