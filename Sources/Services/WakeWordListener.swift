// WakeWordListener.swift — VoxAI Continuous Wake Word Listener
// Wraps SpeechRecognizer + WakeWordDetector to provide hands-free activation.
// Auto-restarts the SFSpeechRecognizer every cycle (iOS limits each task to ~60s).
// Must be paused during active voice input or TTS playback to avoid audio engine conflicts.

import Foundation
import os

private let log = Logger(subsystem: "com.tenx.voxai", category: "WakeWordListener")

/// Continuous "Hey VoxAI" listener.
///
/// Owns a dedicated `SpeechRecognizer` instance (separate audio engine tap) and
/// runs a restart loop. Each transcription cycle:
///   1. Request authorization (idempotent after first grant)
///   2. Start transcription → feed partials to `WakeWordDetector`
///   3. On match → fire `onWake`, auto-pause until `resume()` is called
///   4. On natural end or error → backoff and restart
///
/// Caller MUST pause before starting voice input or TTS playback (only one
/// `AVAudioEngine` can tap the microphone at a time on iOS).
@MainActor
final class WakeWordListener: ObservableObject {

    /// Fires once when the wake word is recognized. Listener auto-pauses after firing.
    var onWake: (() -> Void)?

    /// True when actively running transcription cycles.
    @Published private(set) var isListening = false

    private let recognizer = SpeechRecognizer()
    private var detector = WakeWordDetector()
    private var listenTask: Task<Void, Never>?
    private var wakeWord: String = AppSettings.defaultWakeWord
    private var locale: Locale = Locale(identifier: AppSettings.defaultSpeechLanguage)

    // MARK: - Lifecycle

    /// Begin listening. Idempotent — safe to call when already running.
    /// - Parameters:
    ///   - wakeWord: Phrase to match (case-insensitive substring).
    ///   - locale: Locale for the underlying SFSpeechRecognizer.
    func start(wakeWord: String, locale: Locale) {
        guard !isListening else { return }
        self.wakeWord = wakeWord
        self.locale = locale
        self.detector = WakeWordDetector(wakeWord: wakeWord)
        self.detector.onWake = { [weak self] in
            log.info("wake word detected — firing onWake and auto-pausing")
            self?.handleWakeDetected()
        }
        isListening = true
        log.info("start: wakeWord='\(wakeWord)', locale=\(locale.identifier)")
        startLoop()
    }

    /// Pause listening (e.g. before voice input or TTS). Safe to call when stopped.
    func pause() {
        guard isListening else { return }
        log.info("pause: stopping listener")
        isListening = false
        listenTask?.cancel()
        listenTask = nil
        // Synchronous stop releases the audio engine tap immediately — critical because
        // VoiceButton and TTS will need the mic/speaker right after this call.
        recognizer.stop()
    }

    /// Resume listening after a pause. Re-arms the detector.
    func resume() {
        guard !isListening else { return }
        detector = WakeWordDetector(wakeWord: wakeWord)
        detector.onWake = { [weak self] in
            log.info("wake word detected (resumed) — firing onWake and auto-pausing")
            self?.handleWakeDetected()
        }
        isListening = true
        log.info("resume: re-armed detector")
        startLoop()
    }

    /// Full stop — tears down the listener. Use `start()` to begin again.
    func stop() {
        pause()
    }

    // MARK: - Internal

    private func handleWakeDetected() {
        // Auto-pause so the subsequent voice-input session can use the mic.
        // Caller must `resume()` when returning to idle.
        isListening = false
        listenTask?.cancel()
        listenTask = nil
        // Synchronous cleanup — MUST release the audio engine tap and session before
        // onWake fires, otherwise VoiceButton's startRecording() will collide with
        // this listener's still-active AVAudioEngine tap (only one tap allowed on iOS).
        recognizer.stop()
        onWake?()
    }

    private func startLoop() {
        listenTask?.cancel()
        listenTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled && self.isListening {
                await self.runOneCycle()
                if Task.isCancelled || !self.isListening { break }
                // Brief backoff before restarting (avoids tight loop on persistent errors)
                try? await Task.sleep(nanoseconds: 600_000_000)
            }
        }
    }

    private func runOneCycle() async {
        do {
            try await recognizer.requestAuthorization()
        } catch {
            log.error("auth failed: \(error.localizedDescription) — retrying in 2s")
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            return
        }

        do {
            let stream = try await recognizer.startTranscription(locale: locale)
            for try await partial in stream {
                if Task.isCancelled || !isListening { break }
                detector.process(text: partial)
                if detector.hasFired { return } // match fired, exit cycle
            }
        } catch {
            // Most errors here are expected (recognition timeout, category changes).
            // Loop will retry after backoff.
            log.info("transcription cycle ended: \(error.localizedDescription)")
        }
    }
}
