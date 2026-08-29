// SendConfirmModePicker.swift — VoxAI Voice Send Confirm Mode Picker
// Phase 6: 3 mode cards — smart / autoSilence / manual.

import SwiftUI

struct SendConfirmModePicker: View {
    @Binding var selected: SendConfirmMode
    @Binding var silenceTimeout: Double

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.padding) {
                Text("How should voice messages be sent?")
                    .font(.voxTitleMedium)
                    .foregroundStyle(.voxTextSecondary)
                    .padding(.top, Metrics.padding)

                ForEach(SendConfirmMode.allCases, id: \.self) { mode in
                    modeCard(mode)
                }

                // Silence slider — only relevant for smart mode
                if selected == .smart {
                    silenceSlider
                        .padding(.top, Metrics.padding)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                Spacer(minLength: Metrics.paddingL)
            }
            .padding(Metrics.padding)
        }
        .background(AuroraBackgroundPlaceholder())
        .navigationTitle("Voice Send")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") {
                    Haptics.tap()
                    dismiss()
                }
                .tint(.auroraCyan)
            }
        }
    }

    // MARK: - Card

    @ViewBuilder
    private func modeCard(_ mode: SendConfirmMode) -> some View {
        let isSelected = selected == mode

        Button {
            Haptics.selection()
            withAnimation(reduceMotion ? .none : .voxBouncy) {
                selected = mode
            }
        } label: {
            HStack(spacing: Metrics.padding) {
                ZStack {
                    Circle()
                        .fill(modeGradient(mode))
                        .frame(width: 48, height: 48)
                        .shadow(color: modeColor(mode).opacity(0.4), radius: 8)
                    Image(systemName: modeIcon(mode))
                        .font(.system(size: 22))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(mode.displayName)
                        .font(.voxBodyLarge.weight(.semibold))
                        .foregroundStyle(.voxTextPrimary)
                    Text(mode.detail)
                        .font(.voxCaption)
                        .foregroundStyle(.voxTextSecondary)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? .auroraTeal : .voxTextTertiary)
                    .font(.system(size: 22))
            }
            .padding(Metrics.padding)
            .glassBackground(cornerRadius: Metrics.cardRadius, tint: isSelected ? .auroraTeal : nil)
            .overlay(
                RoundedRectangle(cornerRadius: Metrics.cardRadius)
                    .stroke(isSelected ? Color.auroraTeal.opacity(0.5) : .clear, lineWidth: 1.5)
            )
            .scaleEffect(isSelected ? 1.02 : 1.0)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Mode \(mode.displayName)")
        .accessibilityValue(isSelected ? "Selected" : "")
    }

    // MARK: - Silence Slider

    private var silenceSlider: some View {
        VStack(alignment: .leading, spacing: Metrics.paddingS) {
            HStack {
                Text("Pause before sending")
                    .font(.voxBodyMedium.weight(.semibold))
                    .foregroundStyle(.voxTextPrimary)
                Spacer()
                Text(String(format: "%.1fs", silenceTimeout))
                    .font(.voxBodyMedium.weight(.semibold))
                    .foregroundStyle(.auroraCyan)
                    .monospacedDigit()
            }

            Slider(value: $silenceTimeout, in: 1.0...5.0, step: 0.5) {
                Text("Silence timeout")
            } minimumValueLabel: {
                Text("1.0s").font(.voxCaption).foregroundStyle(.voxTextTertiary)
            } maximumValueLabel: {
                Text("5.0s").font(.voxCaption).foregroundStyle(.voxTextTertiary)
            }
            .tint(.auroraCyan)

            Text("Shorter = faster but may misfire when you think out loud. Longer = more deliberate.")
                .font(.voxCaption)
                .foregroundStyle(.voxTextTertiary)
        }
        .padding(Metrics.padding)
        .glassBackground(cornerRadius: Metrics.cardRadius)
    }

    // MARK: - Mode Styling

    private func modeIcon(_ mode: SendConfirmMode) -> String {
        switch mode {
        case .smart:       return "brain.head.profile"
        case .autoSilence: return "bolt.horizontal"
        case .manual:      return "hand.tap"
        }
    }

    private func modeColor(_ mode: SendConfirmMode) -> Color {
        switch mode {
        case .smart:       return .auroraCyan
        case .autoSilence: return .auroraAmber
        case .manual:      return .auroraPurple
        }
    }

    private func modeGradient(_ mode: SendConfirmMode) -> LinearGradient {
        let color = modeColor(mode)
        return LinearGradient(colors: [color, color.opacity(0.6)], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
