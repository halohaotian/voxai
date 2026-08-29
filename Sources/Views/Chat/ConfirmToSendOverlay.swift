// ConfirmToSendOverlay.swift — VoxAI Multi-modal Send Confirm UI
// Phase 4: shown when voice transcription completes in .smart or .manual mode.
// Preview editable text + 3 buttons: Send / Cancel / Keep Talking.

import SwiftUI

struct ConfirmToSendOverlay: View {
    /// Editable transcription text.
    @Binding var text: String

    /// Callbacks for the three primary actions.
    var onSend: () -> Void
    var onCancel: () -> Void
    var onKeepTalking: () -> Void

    /// When true (smart mode), show a 3s auto-send countdown.
    var autoSendEnabled: Bool = true

    /// Auto-send seconds.
    var autoSendSeconds: TimeInterval = 3.0

    @State private var remainingSeconds: Double = 3.0
    @State private var timer: Timer?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: Metrics.padding) {
            // Header
            HStack {
                Image(systemName: "waveform.circle.fill")
                    .foregroundStyle(.auroraCyan)
                    .font(.system(size: 20, weight: .semibold))
                Text("Ready to send?")
                    .font(.voxTitleMedium)
                    .foregroundStyle(.voxTextPrimary)
                Spacer()
                if autoSendEnabled {
                    Text(String(format: "%.0fs", ceil(remainingSeconds)))
                        .font(.voxBodyMedium.weight(.semibold))
                        .foregroundStyle(.auroraCyan)
                        .monospacedDigit()
                }
            }

            // Editable transcription
            TextField("Your message", text: $text, axis: .vertical)
                .font(.voxBodyLarge)
                .foregroundStyle(.voxTextPrimary)
                .textFieldStyle(.plain)
                .padding(Metrics.padding)
                .background(
                    RoundedRectangle(cornerRadius: Metrics.cardRadius)
                        .fill(.ultraThinMaterial)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: Metrics.cardRadius)
                        .stroke(Color.glassStroke, lineWidth: 0.5)
                )
                .lineLimit(3...6)
                .focused($isTextFieldFocused)

            // Progress ring (smart mode)
            if autoSendEnabled {
                ProgressView(value: max(0, remainingSeconds), total: autoSendSeconds)
                    .progressViewStyle(.linear)
                    .tint(.auroraCyan)
                    .accessibilityHidden(true)
            }

            // Buttons
            HStack(spacing: Metrics.paddingS) {
                Button {
                    Haptics.warning()
                    cancelTimer()
                    onCancel()
                } label: {
                    Label("Cancel", systemImage: "xmark")
                        .font(.voxBodyMedium.weight(.semibold))
                        .foregroundStyle(.voxTextSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Metrics.paddingS)
                        .background(
                            RoundedRectangle(cornerRadius: Metrics.buttonRadius)
                                .fill(.ultraThinMaterial)
                        )
                }
                .buttonStyle(.plain)

                Button {
                    Haptics.tap()
                    cancelTimer()
                    onKeepTalking()
                } label: {
                    Label("Keep Talking", systemImage: "plus.message")
                        .font(.voxBodyMedium.weight(.semibold))
                        .foregroundStyle(.auroraMain)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Metrics.paddingS)
                        .background(
                            RoundedRectangle(cornerRadius: Metrics.buttonRadius)
                                .fill(.ultraThinMaterial)
                        )
                }
                .buttonStyle(.plain)
            }

            // Primary send button
            Button {
                Haptics.confirm()
                cancelTimer()
                onSend()
            } label: {
                Label("Send", systemImage: "arrow.up.circle.fill")
                    .font(.voxBodyLarge.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Metrics.padding)
                    .background(
                        RoundedRectangle(cornerRadius: Metrics.buttonRadius)
                            .fill(LinearGradient(
                                colors: [.auroraCyan, .auroraPurple],
                                startPoint: .leading,
                                endPoint: .trailing
                            ))
                    )
                    .shadow(color: .auroraPurple.opacity(0.4), radius: 8, y: 4)
            }
            .buttonStyle(.plain)
            .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(Metrics.padding)
        .glassBackground(cornerRadius: Metrics.cardRadius + 4)
        .onAppear {
            startTimerIfNeeded()
            Haptics.tap()
        }
        .onDisappear {
            cancelTimer()
        }
    }

    @FocusState private var isTextFieldFocused: Bool

    // MARK: - Auto-send Timer

    private func startTimerIfNeeded() {
        guard autoSendEnabled else { return }
        cancelTimer()
        remainingSeconds = autoSendSeconds
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { t in
            withAnimation(reduceMotion ? nil : .linear(duration: 0.1)) {
                remainingSeconds = max(0, remainingSeconds - 0.1)
            }
            if remainingSeconds <= 0 {
                t.invalidate()
                if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Haptics.confirm()
                    onSend()
                } else {
                    onCancel()
                }
            }
        }
    }

    private func cancelTimer() {
        timer?.invalidate()
        timer = nil
    }
}
