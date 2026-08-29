// CharacterPicker.swift — VoxAI Virtual Character Picker
// 4 character cards: Nova / Orion / Luna / Atlas with avatar previews.

import SwiftUI

struct CharacterPicker: View {
    @Binding var selected: AssistantCharacter
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.padding) {
                Text("Choose Your Companion")
                    .font(.voxTitleMedium)
                    .foregroundStyle(.voxTextSecondary)
                    .padding(.top, Metrics.padding)

                ForEach(AssistantCharacter.allCases, id: \.self) { character in
                    characterCard(character)
                }

                // Selected character greeting preview
                if !selected.greeting.isEmpty {
                    greetingPreview
                        .padding(.top, Metrics.padding)
                }

                Spacer(minLength: Metrics.paddingL)
            }
            .padding(Metrics.padding)
        }
        .background(AuroraBackgroundPlaceholder())
        .navigationTitle("Character")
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
    private func characterCard(_ character: AssistantCharacter) -> some View {
        let isSelected = selected == character

        Button {
            Haptics.selection()
            withAnimation(reduceMotion ? .none : .voxBouncy) {
                selected = character
            }
        } label: {
            HStack(spacing: Metrics.padding) {
                avatarView(character)

                VStack(alignment: .leading, spacing: 2) {
                    Text(character.displayName)
                        .font(.voxBodyLarge.weight(.semibold))
                        .foregroundStyle(.voxTextPrimary)
                    Text(character.detail)
                        .font(.voxCaption)
                        .foregroundStyle(.voxTextSecondary)
                        .lineLimit(2)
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
        .accessibilityLabel("Character \(character.displayName)")
        .accessibilityValue(isSelected ? "Selected" : "")
    }

    // MARK: - Avatar

    @ViewBuilder
    private func avatarView(_ character: AssistantCharacter) -> some View {
        let gradient = LinearGradient(
            colors: character.gradientColors,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        let shadowColor = character.gradientColors.first ?? .clear

        ZStack {
            Circle()
                .fill(gradient)
                .frame(width: 56, height: 56)
                .shadow(color: shadowColor.opacity(0.4), radius: 8)

            Image(systemName: character.sfSymbolName)
                .font(.system(size: 28))
                .foregroundStyle(.white)
        }
    }

    // MARK: - Greeting Preview

    private var greetingPreview: some View {
        VStack(alignment: .leading, spacing: Metrics.paddingS) {
            Text("Preview")
                .font(.voxCaption.weight(.semibold))
                .foregroundStyle(.voxTextTertiary)
                .textCase(.uppercase)

            HStack(alignment: .top, spacing: Metrics.paddingS) {
                avatarView(selected)
                    .scaleEffect(0.7)

                VStack(alignment: .leading, spacing: 4) {
                    Text(selected.displayName)
                        .font(.voxBodyMedium.weight(.semibold))
                        .foregroundStyle(.voxTextPrimary)
                    Text(selected.greeting)
                        .font(.voxBodySmall)
                        .foregroundStyle(.voxTextSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()
            }
            .padding(Metrics.padding)
            .glassBackground(cornerRadius: Metrics.cardRadius)
        }
    }
}
