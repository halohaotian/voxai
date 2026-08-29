// AppearancePicker.swift — VoxAI Theme Appearance Picker (Agent D)
// 3 appearance cards: aurora / midnight / dawn with color previews.

import SwiftUI

struct AppearancePicker: View {
    @Binding var selected: AppAppearance
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.padding) {
                Text("Choose Appearance Theme")
                    .font(.voxTitleMedium)
                    .foregroundStyle(.voxTextSecondary)
                    .padding(.top, Metrics.padding)

                ForEach(AppAppearance.allCases, id: \.self) { appearance in
                    appearanceCard(appearance)
                }

                Spacer(minLength: Metrics.paddingL)
            }
            .padding(Metrics.padding)
        }
        .background(AuroraBackgroundPlaceholder())
        .navigationTitle("Appearance")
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

    @ViewBuilder
    private func appearanceCard(_ appearance: AppAppearance) -> some View {
        let isSelected = selected == appearance

        Button {
            Haptics.selection()
            withAnimation(reduceMotion ? .none : .voxBouncy) {
                selected = appearance
            }
        } label: {
            HStack(spacing: Metrics.padding) {
                // Color preview circle
                ZStack {
                    Circle()
                        .fill(previewGradient(for: appearance))
                        .frame(width: 48, height: 48)
                        .shadow(color: previewShadow(for: appearance), radius: 8)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(appearance.displayName)
                        .font(.voxBodyLarge.weight(.semibold))
                        .foregroundStyle(.voxTextPrimary)
                    Text(description(for: appearance))
                        .font(.voxCaption)
                        .foregroundStyle(.voxTextSecondary)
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
        .accessibilityLabel("Appearance \(appearance.displayName)")
        .accessibilityValue(isSelected ? "Selected" : "")
    }

    // MARK: - Appearance Metadata

    private func previewGradient(for appearance: AppAppearance) -> LinearGradient {
        switch appearance {
        case .aurora:
            return .auroraMain
        case .midnight:
            return LinearGradient(colors: [Color.auroraDeep, Color.auroraMid], startPoint: .top, endPoint: .bottom)
        case .dawn:
            return LinearGradient(colors: [.auroraAmber, .auroraPink], startPoint: .top, endPoint: .bottom)
        }
    }

    private func previewShadow(for appearance: AppAppearance) -> Color {
        switch appearance {
        case .aurora:   return .auroraCyan.opacity(0.4)
        case .midnight: return .auroraDeep.opacity(0.6)
        case .dawn:     return .auroraAmber.opacity(0.4)
        }
    }

    private func description(for appearance: AppAppearance) -> String {
        switch appearance {
        case .aurora:   return "Deep aurora with full flowing gradients"
        case .midnight: return "Pure deep-space blue, calm and focused"
        case .dawn:     return "Warm dawn with amber-pink tones"
        }
    }
}
