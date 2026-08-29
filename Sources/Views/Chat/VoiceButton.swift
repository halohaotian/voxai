// VoiceButton.swift — VoxAI 按住说话按钮（Signature Moment #2）
// 默认 mic.fill + auroraMainGradient；按下 scale 1.15 + .voxBouncy；录音中显示 WaveformView
//
// 注意：SpeechRecognizer 是 actor，不能 @ObservedObject
// AudioWaveformEngine 是 @MainActor ObservableObject，可以 @ObservedObject

import SwiftUI
import os

private let log = Logger(subsystem: "com.tenx.voxai", category: "VoiceButton")
private let silenceLog = Logger(subsystem: "com.tenx.voxai", category: "VoiceButton-Silence")

struct VoiceButton: View {
    // AudioWaveformEngine 是 ObservableObject，用于驱动波形动画
    @ObservedObject var waveformEngine: AudioWaveformEngine

    // SpeechRecognizer 是 actor，作为引用传递
    var speechRecognizer: SpeechRecognizer?

    // Locale injected from settings (replaces hardcoded zh-CN).
    var locale: Locale = Locale(identifier: "en-US")

    /// Silence timeout for auto-stop (from settings).
    var silenceTimeoutSeconds: Double = 1.5

    /// Send confirm mode controls whether silence detection runs.
    var sendConfirmMode: SendConfirmMode = .smart

    /// Incremented by the parent to programmatically trigger recording (e.g. on wake word).
    /// When this value changes to a non-zero value, `startRecording()` runs automatically
    /// without requiring a tap on the mic.
    var autoStartToken: Int = 0

    @State private var isRecording = false
    @State private var isPressed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var onTranscriptionComplete: ((String) -> Void)?
    var onTranscriptionPartial: ((String) -> Void)?
    var onError: ((String) -> Void)?

    // 语音转录任务
    @State private var transcriptionTask: Task<Void, Never>?

    // RMS 消费任务 — 从 recognizer.audioLevel 流读取
    @State private var audioLevelTask: Task<Void, Never>?

    // 静音检测器
    @State private var silenceDetector = SilenceDetector()

    /// True when silence detection should be active (not .manual mode).
    private var silenceDetectionEnabled: Bool {
        sendConfirmMode == .smart || sendConfirmMode == .autoSilence
    }

    var body: some View {
        VStack(spacing: Metrics.paddingS) {
            if isRecording {
                // 录音中显示波形
                WaveformView(engine: waveformEngine)
                    .frame(maxWidth: 200)
                    .transition(.scale(scale: 0.5).combined(with: .opacity))
            }

            ZStack {
                // 外圈脉冲（录音中）
                if isRecording && !reduceMotion {
                    Circle()
                        .stroke(Color.auroraCyan.opacity(0.3), lineWidth: 2)
                        .frame(width: Metrics.micButtonSize + 16, height: Metrics.micButtonSize + 16)
                        .scaleEffect(isPressed ? 1.25 : 1.0)
                        .opacity(isPressed ? 0.0 : 0.6)
                        .animation(reduceMotion ? nil : .voxBouncy.repeatForever(autoreverses: true), value: isRecording)
                }

                // 主按钮
                Circle()
                    .fill(.assistantAvatar)
                    .frame(width: Metrics.micButtonSize, height: Metrics.micButtonSize)
                    .scaleEffect(isPressed ? 1.15 : 1.0)
                    .shadow(color: Color.auroraPurple.opacity(isRecording ? 0.6 : 0.3), radius: isRecording ? 16 : 8, y: 4)
                    .animation(reduceMotion ? nil : .voxBouncy, value: isPressed)
                    .animation(reduceMotion ? nil : .voxSpring, value: isRecording)

                Image(systemName: isRecording ? "waveform.circle.fill" : "mic.fill")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(.white)
                    .scaleEffect(isPressed ? 1.15 : 1.0)
                    .animation(reduceMotion ? nil : .voxBouncy, value: isPressed)
            }
            .frame(width: Metrics.micButtonSize + 20, height: Metrics.micButtonSize + 20)
            .contentShape(Circle())
            .accessibilityLabel(isRecording ? "Recording. Release to send." : "Tap and hold to speak")
            .accessibilityAddTraits(.isButton)
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: isRecording)
        .onTapGesture {
            toggleRecording()
        }
        .onChange(of: autoStartToken) { _, newValue in
            // Wake word (or other parent trigger) — start recording automatically.
            // No manual tap required.
            guard newValue > 0, !isRecording else { return }
            log.info("autoStartToken changed to \(newValue) — auto-starting recording")
            startRecording()
        }
    }

    private func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }

    private func startRecording() {
        log.info("startRecording: locale=\(locale.identifier), silenceTimeout=\(silenceTimeoutSeconds)s, mode=\(sendConfirmMode.rawValue)")

        withAnimation(.voxBouncy) {
            isRecording = true
            isPressed = true
        }

        // 短暂延迟后恢复 scale（按下反馈）
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation(.voxSpring) {
                isPressed = false
            }
        }

        // 启动录音引擎
        waveformEngine.start()

        // 启动语音识别（先请求权限 — 真机首次使用时必须触发系统弹窗）
        guard let recognizer = speechRecognizer else { return }

        transcriptionTask = Task {
            do {
                try await recognizer.requestAuthorization()
            } catch {
                log.error("authorization failed: \(error.localizedDescription)")
                await MainActor.run {
                    stopRecordingInternal()
                    onError?(error.localizedDescription)
                }
                return
            }

            await MainActor.run { configureSilenceDetector() }

            var finalText = ""
            do {
                let stream = try await recognizer.startTranscription(locale: locale)
                for try await partial in stream {
                    finalText = partial
                    await MainActor.run {
                        onTranscriptionPartial?(partial)
                    }
                }
                // Stream ended (natural completion OR user-triggered recognizer.stop()).
                await MainActor.run {
                    silenceLog.info("onTranscriptionComplete fired with finalText='\(finalText.prefix(50))'")
                    onTranscriptionComplete?(finalText)
                }
            } catch {
                log.error("transcription failed: \(error.localizedDescription)")

                await MainActor.run {
                    stopRecordingInternal()
                    if !finalText.isEmpty {
                        onTranscriptionComplete?(finalText)
                    } else {
                        onError?(error.localizedDescription)
                    }
                }
            }
        }

        // 启动 RMS 消费任务 — 从 recognizer.audioLevel 流读取
        audioLevelTask = Task { @MainActor in
            let levelStream = recognizer.audioLevel
            for await rms in levelStream {
                // Feed waveform engine
                waveformEngine.feed(rms: rms)

                // Feed silence detector (if enabled)
                if silenceDetectionEnabled && !silenceDetector.hasFired {
                    silenceDetector.feed(rms: rms)
                }
            }
        }
    }

    /// Configures the silence detector callback. Called after auth succeeds so
    /// `onSilence` runs on a stable isRecording=true state.
    private func configureSilenceDetector() {
        guard silenceDetectionEnabled else {
            silenceLog.info("silence detection disabled (mode=\(sendConfirmMode.rawValue))")
            return
        }
        silenceDetector.requiredDuration = silenceTimeoutSeconds
        silenceDetector.threshold = 0.05
        silenceDetector.reset()
        silenceDetector.onSilence = {
            silenceLog.info("silence fired after \(self.silenceTimeoutSeconds)s, stopping recording")
            stopRecording()
        }
        silenceLog.info("silence detector armed: timeout=\(silenceTimeoutSeconds)s")
    }

    /// Internal teardown used by error paths — does NOT call onTranscriptionComplete.
    private func stopRecordingInternal() {
        guard isRecording else { return }
        withAnimation(.voxBouncy) {
            isRecording = false
            isPressed = false
        }
        waveformEngine.stop()
        audioLevelTask?.cancel()
        audioLevelTask = nil
        silenceDetector.onSilence = nil
        silenceDetector.reset()
        if let recognizer = speechRecognizer {
            Task { await recognizer.stop() }
        }
        transcriptionTask = nil
    }

    func stopRecording() {
        guard isRecording else { return }

        withAnimation(.voxBouncy) {
            isRecording = false
            isPressed = false
        }

        waveformEngine.stop()

        // 取消 RMS 消费任务
        audioLevelTask?.cancel()
        audioLevelTask = nil

        // 重置静音检测器（为下次录音准备）
        silenceDetector.onSilence = nil
        silenceDetector.reset()

        if let recognizer = speechRecognizer {
            Task { await recognizer.stop() }
        }

        transcriptionTask = nil
    }
}

#if DEBUG
// Preview depends on AudioWaveformEngine from Agent B.
// Uncomment after Agent B completes:
// #Preview {
//     VoiceButton(
//         waveformEngine: AudioWaveformEngine(),
//         speechRecognizer: nil
//     )
//     .padding()
//     .background(Color.auroraDeep)
// }
#endif
