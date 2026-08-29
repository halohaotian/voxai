// AddProviderSheet.swift — VoxAI Add Provider Sheet (Agent D)
// Reusable sheet for adding a new provider from Settings.

import SwiftUI

struct AddProviderSheet: View {
    @EnvironmentObject var providerStore: ProviderStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var selectedProvider: APIProvider = .openai
    @State private var apiKey: String = ""
    @State private var modelName: String = APIProvider.openai.defaultModel
    @State private var displayName: String = ""
    @State private var customBaseURL: String = ""
    @State private var isSaving = false
    @State private var validationError: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Metrics.paddingL) {
                    // Provider picker
                    APIProviderPicker(
                        selected: $selectedProvider,
                        modelName: $modelName,
                        customBaseURL: $customBaseURL
                    )

                    // API Key input
                    VStack(alignment: .leading, spacing: Metrics.paddingS) {
                        Label("API Key", systemImage: "key.fill")
                            .font(.voxBodyMedium.weight(.semibold))
                            .foregroundStyle(.voxTextSecondary)

                        SecureField("sk-...", text: $apiKey)
                            .font(.voxBodyLarge)
                            .textFieldStyle(.plain)
                            .padding(Metrics.paddingS + 4)
                            .glassBackground(cornerRadius: Metrics.buttonRadius)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)

                        Link(destination: docURL(for: selectedProvider)) {
                            HStack(spacing: 4) {
                                Image(systemName: "questionmark.circle")
                                Text("How to get \(selectedProvider.displayName) API Key?")
                            }
                            .font(.voxBodySmall)
                            .foregroundStyle(.auroraCyan)
                        }
                    }

                    // Display name
                    VStack(alignment: .leading, spacing: Metrics.paddingS) {
                        Label("Display Name (Optional)", systemImage: "tag")
                            .font(.voxBodyMedium.weight(.semibold))
                            .foregroundStyle(.voxTextSecondary)

                        TextField("", text: $displayName, prompt: Text("e.g., My \(selectedProvider.displayName)"))
                            .font(.voxBodyLarge)
                            .textFieldStyle(.plain)
                            .padding(Metrics.paddingS + 4)
                            .glassBackground(cornerRadius: Metrics.buttonRadius)
                    }

                    // Error
                    if let err = validationError {
                        Label(err, systemImage: "exclamationmark.triangle.fill")
                            .font(.voxBodySmall)
                            .foregroundStyle(.auroraPink)
                            .padding(Metrics.paddingS)
                            .glassBackground(cornerRadius: Metrics.chipRadius, tint: .auroraPink)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    // Save button
                    Button {
                        Haptics.tap()
                        Task { await save() }
                    } label: {
                        HStack(spacing: Metrics.paddingS) {
                            if isSaving {
                                ProgressView().tint(.white)
                            }
                            Text(isSaving ? "Validating..." : "Add")
                        }
                        .font(.voxBodyLarge.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: Metrics.mainCTAHeight)
                    }
                    .buttonStyle(.plain)
                    .background(
                        Capsule().fill(apiKey.isEmpty || isSaving ? AnyShapeStyle(.auroraMain.opacity(0.4)) : AnyShapeStyle(.auroraMain))
                    )
                    .disabled(apiKey.isEmpty || isSaving)
                    .sensoryFeedback(.impact(weight: .medium), trigger: isSaving)
                }
                .padding(Metrics.padding)
                .padding(.bottom, Metrics.paddingXL)
            }
            .background(AuroraBackgroundPlaceholder())
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Add Provider")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        Haptics.tap()
                        dismiss()
                    }
                    .tint(.voxTextSecondary)
                }
            }
        }
        .animation(reduceMotion ? .none : .voxSpring, value: validationError)
    }

    // MARK: - Save

    private func save() async {
        isSaving = true
        validationError = nil

        // Validate custom URL when required
        if selectedProvider.requiresCustomURL {
            let trimmed = customBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty,
                  URL(string: trimmed) != nil,
                  trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") else {
                validationError = "A valid http(s) URL base is required for custom providers"
                Haptics.error()
                isSaving = false
                return
            }
        }

        let trimmedURL = customBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let override: String? = (selectedProvider.requiresCustomURL || !trimmedURL.isEmpty) ? trimmedURL : nil

        let config = APIProviderConfig(
            provider: selectedProvider,
            displayName: displayName.isEmpty ? selectedProvider.displayName : displayName,
            apiKeyRef: "",
            modelName: modelName,
            isActive: false,
            baseURLOverride: override
        )

        var configAdded = false

        do {
            try providerStore.add(config)
            configAdded = true

            let ref = try await KeychainStore.shared.save(apiKey, for: config.id)
            config.apiKeyRef = ref
            try providerStore.update(config)

            let valid = try await LLMService.shared.validate(provider: config)

            if valid {
                Haptics.success()
                dismiss()
            } else {
                validationError = "API Key is invalid or network is unreachable"
                Haptics.error()
                if configAdded {
                    try? await KeychainStore.shared.delete(ref: config.apiKeyRef)
                    try? providerStore.remove(config.id)
                }
            }
        } catch {
            validationError = error.localizedDescription
            Haptics.error()
            if configAdded {
                try? await KeychainStore.shared.delete(ref: config.apiKeyRef)
                try? providerStore.remove(config.id)
            }
        }

        isSaving = false
    }

    private func docURL(for provider: APIProvider) -> URL {
        switch provider {
        case .openai:          return URL(string: "https://platform.openai.com/api-keys")!
        case .anthropic:       return URL(string: "https://console.anthropic.com/settings/keys")!
        case .deepseek:        return URL(string: "https://platform.deepseek.com/api_keys")!
        case .glm:             return URL(string: "https://open.bigmodel.cn/usercenter/proj-mgmt/apikeys")!
        case .customOpenAI:    return URL(string: "https://platform.openai.com/docs/api-reference")!
        case .customAnthropic: return URL(string: "https://docs.anthropic.com/en/api/getting-started")!
        case .mock:            return URL(string: "https://example.com")!
        }
    }
}

#Preview {
    AddProviderSheet()
        .preferredColorScheme(.dark)
}
