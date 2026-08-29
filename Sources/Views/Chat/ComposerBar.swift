// ComposerBar.swift — VoxAI 底部输入栏
// 玻璃磨砂面板，支持 text / voice 双模式切换
// [VoiceButton/keyboard] [TextField/"正在聆听..."] [Send]

import SwiftUI

struct ComposerBar: View {
    @Binding var text: String
    @Binding var mode: ComposerMode
    var onSend: () -> Void
    var isListening: Bool = false
    var partialTranscript: String = ""

    // VoiceButton 组件
    var waveformEngine: AudioWaveformEngine
    var speechRecognizer: SpeechRecognizer?
    var speechLocale: Locale = Locale(identifier: "en-US")
    var onTranscriptionComplete: ((String) -> Void)?
    var onTranscriptionPartial: ((String) -> Void)?
    var onVoiceError: ((String) -> Void)?

    // Phase 4: confirm overlay callbacks
    var onConfirmSend: (() -> Void)? = nil
    var onConfirmCancel: (() -> Void)? = nil
    var onConfirmKeepTalking: (() -> Void)? = nil
    var autoSendEnabled: Bool = true

    // Phase 3: silence detection settings
    var silenceTimeoutSeconds: Double = 1.5
    var sendConfirmMode: SendConfirmMode = .smart

    /// Wake-word-driven auto-start signal — forwarded to VoiceButton.
    var voiceAutoStartToken: Int = 0

    enum ComposerMode: String, CaseIterable {
        case text
        case voice
        case confirming   // Phase 4: pending user confirm
    }

    @FocusState private var isTextFieldFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 0) {
            // Phase 4: confirm overlay mode
            if mode == .confirming {
                ConfirmToSendOverlay(
                    text: $text,
                    onSend: { onConfirmSend?() },
                    onCancel: { onConfirmCancel?() },
                    onKeepTalking: { onConfirmKeepTalking?() },
                    autoSendEnabled: autoSendEnabled
                )
                .padding(.bottom, Metrics.paddingS)
                .transition(.scale(scale: 0.85).combined(with: .opacity))
            } else if mode == .voice {
                VoiceButton(
                    waveformEngine: waveformEngine,
                    speechRecognizer: speechRecognizer,
                    locale: speechLocale,
                    silenceTimeoutSeconds: silenceTimeoutSeconds,
                    sendConfirmMode: sendConfirmMode,
                    autoStartToken: voiceAutoStartToken,
                    onTranscriptionComplete: onTranscriptionComplete,
                    onTranscriptionPartial: onTranscriptionPartial,
                    onError: onVoiceError
                )
                .padding(.bottom, Metrics.paddingS)
                .transition(.scale(scale: 0.8).combined(with: .opacity))
            }

            HStack(spacing: Metrics.paddingS) {
                // 左侧：模式切换按钮
                modeToggleButton

                // 中间：输入区
                if mode == .text {
                    textField
                } else {
                    listeningArea
                }

                // 右侧：发送按钮
                if mode == .text && !text.isEmpty {
                    sendButton
                }
            }
            .padding(.horizontal, Metrics.padding)
            .padding(.vertical, Metrics.paddingS)
            .glassBackground(cornerRadius: Metrics.composerRadius)
        }
        .padding(.horizontal, Metrics.padding)
        .padding(.bottom, Metrics.paddingS)
        .animation(reduceMotion ? nil : .voxSpring, value: mode)
        .animation(reduceMotion ? nil : .voxSnappy, value: text.isEmpty)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button {
                    Haptics.tap()
                    isTextFieldFocused = false
                } label: {
                    Image(systemName: "keyboard.chevron.compact.down.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.auroraMain)
                }
                .accessibilityLabel("Dismiss keyboard")
            }
        }
    }

    // MARK: - Mode Toggle

    private var modeToggleButton: some View {
        Button {
            Haptics.tap()
            withAnimation(reduceMotion ? nil : .voxBouncy) {
                mode = (mode == .text) ? .voice : .text
                if mode == .text {
                    isTextFieldFocused = true
                } else {
                    isTextFieldFocused = false
                }
            }
        } label: {
            Image(systemName: mode == .text ? "mic.fill" : "keyboard.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.auroraMain)
                .frame(width: Metrics.sendButtonSize, height: Metrics.sendButtonSize)
                .background(
                    Circle()
                        .fill(.ultraThinMaterial)
                )
                .overlay(
                    Circle().stroke(Color.glassStroke, lineWidth: 0.5)
                )
        }
        .sensoryFeedback(.selection, trigger: mode)
        .accessibilityLabel(mode == .text ? "Switch to voice input" : "Switch to text input")
    }

    // MARK: - Text Field

    private var textField: some View {
        TextField("Type a message...", text: $text, axis: .vertical)
            .font(.voxBodyLarge)
            .foregroundStyle(Color.voxTextPrimary)
            .textFieldStyle(.plain)
            .lineLimit(1...5)
            .focused($isTextFieldFocused)
            .submitLabel(.send)
            .onSubmit {
                if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    onSend()
                }
            }
            .padding(.horizontal, Metrics.paddingS)
            .padding(.vertical, Metrics.paddingXS)
    }

    // MARK: - Listening Area

    private var listeningArea: some View {
        HStack {
            if isListening {
                Text(partialTranscript.isEmpty ? "Tap the mic to start speaking" : partialTranscript)
                    .font(.voxBodyLarge)
                    .foregroundStyle(partialTranscript.isEmpty ? Color.voxTextTertiary : Color.voxTextPrimary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            } else {
                Text("Tap the mic to start speaking")
                    .font(.voxBodyLarge)
                    .foregroundStyle(Color.voxTextTertiary)
            }
            Spacer()
        }
        .padding(.horizontal, Metrics.paddingS)
        .padding(.vertical, Metrics.paddingXS)
    }

    // MARK: - Send Button

    private var sendButton: some View {
        Button {
            Haptics.confirm()
            onSend()
        } label: {
            Image(systemName: "arrow.up.circle.fill")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.auroraMain)
                .frame(width: Metrics.sendButtonSize, height: Metrics.sendButtonSize)
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: text)
        .transition(.scale.combined(with: .opacity))
        .animation(reduceMotion ? nil : .voxBouncy, value: text.isEmpty)
        .accessibilityLabel("Send message")
    }
}

#if DEBUG
// Preview depends on AudioWaveformEngine from Agent B.
// Uncomment after Agent B completes:
// #Preview {
//     ComposerBar(
//         text: .constant("你好"),
//         mode: .constant(.text),
//         onSend: {},
//         waveformEngine: AudioWaveformEngine(),
//         speechRecognizer: nil
//     )
//     .background(Color.auroraDeep)
// }
#endif
