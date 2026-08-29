// APIProviderPicker.swift — VoxAI Provider Selection Cards (Agent D)
// 4-provider horizontal picker used in APIKeySetupScreen and Settings.

import SwiftUI

struct APIProviderPicker: View {
    @Binding var selected: APIProvider
    @Binding var modelName: String
    @Binding var customBaseURL: String

    /// Parent-provided closure that fetches models. Returns built-in list on failure.
    var fetchModelsAsync: (() async -> [String])? = nil

    @State private var availableModels: [String] = []
    @State private var isLoadingModels = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.paddingS) {
            Text("Select AI Provider")
                .font(.voxBodyMedium.weight(.semibold))
                .foregroundStyle(.voxTextSecondary)

            // Provider cards — horizontal scroll for all providers
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Metrics.paddingS) {
                    ForEach(APIProvider.allCases.filter { $0 != .mock }, id: \.self) { provider in
                        providerCard(for: provider)
                    }
                }
                .padding(.vertical, 2)
            }

            // Custom URL base field — only shown for custom providers
            if selected.requiresCustomURL {
                VStack(alignment: .leading, spacing: Metrics.paddingXS) {
                    Label("Custom URL Base", systemImage: "link.badge.plus")
                        .font(.voxCaption.weight(.medium))
                        .foregroundStyle(.voxTextTertiary)

                    TextField("https://your-provider.com/v1", text: $customBaseURL)
                        .font(.voxBodyMedium)
                        .textFieldStyle(.plain)
                        .padding(Metrics.paddingS)
                        .glassBackground(cornerRadius: Metrics.buttonRadius)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)

                    Text("Enter the base URL — VoxAI will append /chat/completions or /messages automatically.")
                        .font(.voxCaption)
                        .foregroundStyle(.voxTextTertiary)
                }
            }

            // Model picker for selected provider
            VStack(alignment: .leading, spacing: Metrics.paddingXS) {
                HStack {
                    Text("Model")
                        .font(.voxCaption.weight(.medium))
                        .foregroundStyle(.voxTextTertiary)
                    Spacer()
                    if isLoadingModels {
                        ProgressView()
                            .scaleEffect(0.7)
                    } else if fetchModelsAsync != nil {
                        Button {
                            Haptics.tap()
                            Task { await refreshModels() }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.voxCaption.weight(.medium))
                                .foregroundStyle(.voxTextTertiary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Refresh model list")
                    }
                }
                Picker("Model", selection: $modelName) {
                    let models = availableModels.isEmpty ? selected.suggestedModels : availableModels
                    ForEach(models, id: \.self) { model in
                        Text(model).tag(model)
                    }
                }
                .pickerStyle(.menu)
                .tint(.auroraCyan)

                // Inline editor for custom models not in fetched list
                if selected.requiresCustomURL {
                    TextField("Model name", text: $modelName)
                        .font(.voxBodyMedium)
                        .textFieldStyle(.plain)
                        .padding(Metrics.paddingS)
                        .glassBackground(cornerRadius: Metrics.buttonRadius)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
            }
        }
    }

    @ViewBuilder
    private func providerCard(for provider: APIProvider) -> some View {
        let isSelected = selected == provider

        Button {
            Haptics.selection()
            withAnimation(reduceMotion ? .none : .voxBouncy) {
                selected = provider
                modelName = provider.defaultModel
            }
        } label: {
            VStack(spacing: Metrics.paddingS) {
                // Logo color block
                ZStack {
                    Circle()
                        .fill(gradientFor(provider))
                        .frame(width: 36, height: 36)
                    Image(systemName: iconFor(provider))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                }

                Text(provider.displayName)
                    .font(.voxCaption.weight(.semibold))
                    .foregroundStyle(isSelected ? .voxTextPrimary : .voxTextSecondary)
                    .lineLimit(1)
            }
            .frame(width: 80, height: 80)
            .glassBackground(cornerRadius: Metrics.chipRadius, tint: isSelected ? .auroraCyan : nil)
            .overlay(
                RoundedRectangle(cornerRadius: Metrics.chipRadius)
                    .stroke(isSelected ? Color.auroraCyan : .clear, lineWidth: 2)
            )
            .scaleEffect(isSelected ? 1.05 : 1.0)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(provider.displayName) provider")
        .accessibilityValue(isSelected ? "Selected" : "")
    }

    private func gradientFor(_ provider: APIProvider) -> LinearGradient {
        switch provider {
        case .openai:          return LinearGradient(colors: [.auroraTeal, .auroraCyan], startPoint: .top, endPoint: .bottom)
        case .anthropic:       return LinearGradient(colors: [.auroraAmber, .auroraPink], startPoint: .top, endPoint: .bottom)
        case .deepseek:        return LinearGradient(colors: [.auroraPurple, .auroraCyan], startPoint: .top, endPoint: .bottom)
        case .glm:             return LinearGradient(colors: [.auroraPink, .auroraPurple], startPoint: .top, endPoint: .bottom)
        case .customOpenAI:    return LinearGradient(colors: [.auroraTeal, .auroraMid], startPoint: .top, endPoint: .bottom)
        case .customAnthropic: return LinearGradient(colors: [.auroraAmber, .auroraMid], startPoint: .top, endPoint: .bottom)
        case .mock:            return LinearGradient(colors: [.voxTextTertiary, .auroraMid], startPoint: .top, endPoint: .bottom)
        }
    }

    private func iconFor(_ provider: APIProvider) -> String {
        switch provider {
        case .openai:          return "brain.head.profile"
        case .anthropic:       return "sparkle"
        case .deepseek:        return "wave.3.right"
        case .glm:             return "bolt.fill"
        case .customOpenAI:    return "link.circle"
        case .customAnthropic: return "link.circle"
        case .mock:            return "questionmark.diamond"
        }
    }

    // MARK: - Model Refresh

    private func refreshModels() async {
        guard let fetch = fetchModelsAsync else { return }
        isLoadingModels = true
        let models = await fetch()
        availableModels = models
        // If current model isn't in fetched list, snap to first available.
        if !models.isEmpty && !models.contains(modelName) {
            modelName = models.first ?? selected.defaultModel
        }
        isLoadingModels = false
    }
}
