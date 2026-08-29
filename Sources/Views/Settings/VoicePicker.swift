// VoicePicker.swift — VoxAI Voice Selection (Agent D)
// Lists available AVSpeechSynthesisVoice with preview playback.

import SwiftUI
import AVFoundation

struct VoicePicker: View {
    @Binding var selectedVoiceID: String
    @Binding var speechLanguage: String

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var previewingVoiceID: String?
    @State private var availableVoices: [AVSpeechSynthesisVoice] = []

    private let synthesizer = AVSpeechSynthesizer()

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.paddingS) {
                // Language filter
                VStack(alignment: .leading, spacing: Metrics.paddingS) {
                    Text("Language")
                        .font(.voxBodyMedium.weight(.semibold))
                        .foregroundStyle(.voxTextSecondary)

                    Picker("Language", selection: $speechLanguage) {
                        Text("Chinese").tag("zh-CN")
                        Text("English (US)").tag("en-US")
                        Text("English (UK)").tag("en-GB")
                        Text("日本語").tag("ja-JP")
                    }
                    .pickerStyle(.segmented)
                }
                .padding(Metrics.padding)
                .glassBackground(cornerRadius: Metrics.cardRadius)

                // Voice list
                VStack(spacing: Metrics.paddingS) {
                    ForEach(filteredVoices, id: \.identifier) { voice in
                        voiceRow(voice)
                    }
                    if filteredVoices.isEmpty {
                        Text("No voices available for this language")
                            .font(.voxBodyMedium)
                            .foregroundStyle(.voxTextTertiary)
                            .padding(Metrics.paddingL)
                    }
                }
            }
            .padding(Metrics.padding)
        }
        .background(AuroraBackgroundPlaceholder())
        .navigationTitle("Voice Selection")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") {
                    Haptics.tap()
                    stopPreview()
                    dismiss()
                }
                .tint(.auroraCyan)
            }
        }
        .onAppear {
            loadVoices()
        }
        .onDisappear {
            stopPreview()
        }
    }

    private var filteredVoices: [AVSpeechSynthesisVoice] {
        let langPrefix = String(speechLanguage.prefix(2))
        return availableVoices.filter { voice in
            voice.language.hasPrefix(langPrefix)
        }
    }

    @ViewBuilder
    private func voiceRow(_ voice: AVSpeechSynthesisVoice) -> some View {
        let isSelected = selectedVoiceID == voice.identifier
        let isPreviewing = previewingVoiceID == voice.identifier

        Button {
            Haptics.selection()
            withAnimation(reduceMotion ? .none : .voxBouncy) {
                selectedVoiceID = voice.identifier
                speechLanguage = voice.language
            }
        } label: {
            HStack(spacing: Metrics.padding) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(voice.name)
                        .font(.voxBodyMedium.weight(.semibold))
                        .foregroundStyle(.voxTextPrimary)
                    Text("\(flagEmoji(for: voice.language)) \(voice.language) · \(qualityLabel(voice))")
                        .font(.voxCaption)
                        .foregroundStyle(.voxTextSecondary)
                }

                Spacer()

                // Preview button
                Button {
                    Haptics.tap()
                    previewVoice(voice)
                } label: {
                    Image(systemName: isPreviewing ? "stop.circle.fill" : "play.circle.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(isPreviewing ? .auroraPink : .auroraCyan)
                }
                .buttonStyle(.plain)

                // Selection indicator
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? .auroraTeal : .voxTextTertiary)
                    .font(.system(size: 20))
            }
            .padding(Metrics.padding)
            .glassBackground(cornerRadius: Metrics.cardRadius, tint: isSelected ? .auroraTeal : nil)
            .overlay(
                RoundedRectangle(cornerRadius: Metrics.cardRadius)
                    .stroke(isSelected ? Color.auroraTeal.opacity(0.5) : .clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Voice \(voice.name), language \(voice.language)")
        .accessibilityValue(isSelected ? "Selected" : "")
    }

    // MARK: - Logic

    private func loadVoices() {
        availableVoices = AVSpeechSynthesisVoice.speechVoices()
    }

    private func previewVoice(_ voice: AVSpeechSynthesisVoice) {
        stopPreview()

        if previewingVoiceID == voice.identifier {
            previewingVoiceID = nil
            return
        }

        previewingVoiceID = voice.identifier

        let utterance = AVSpeechUtterance(string: previewText(for: voice.language))
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate

        // Simple delegate-free approach: speak and clear after
        synthesizer.speak(utterance)

        // Clear preview state after a delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            if previewingVoiceID == voice.identifier {
                withAnimation(reduceMotion ? .none : .voxSpring) {
                    previewingVoiceID = nil
                }
            }
        }
    }

    private func stopPreview() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        previewingVoiceID = nil
    }

    private func previewText(for language: String) -> String {
        if language.hasPrefix("zh") { return "你好，我是 VoxAI 语音助手，很高兴认识你。" }
        if language.hasPrefix("ja") { return "こんにちは、VoxAI 音声アシスタントです。" }
        return "Hello, I'm VoxAI, your voice AI assistant."
    }

    private func qualityLabel(_ voice: AVSpeechSynthesisVoice) -> String {
        switch voice.quality {
        case .enhanced: return "Enhanced"
        case .premium:  return "Premium"
        default:        return "Standard"
        }
    }

    private func flagEmoji(for language: String) -> String {
        if language.hasPrefix("zh") { return "🇨🇳" }
        if language.hasPrefix("en-US") { return "🇺🇸" }
        if language.hasPrefix("en-GB") { return "🇬🇧" }
        if language.hasPrefix("ja") { return "🇯🇵" }
        return "🌐"
    }
}
