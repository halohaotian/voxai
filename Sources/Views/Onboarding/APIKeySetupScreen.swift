// APIKeySetupScreen.swift — VoxAI Core Onboarding (Agent D)
// The critical screen: select provider, input API Key, validate, and activate.
// API Key never appears in plaintext outside SecureField / KeychainStore.

import SwiftUI
import os

private let log = Logger(subsystem: "com.tenx.voxai", category: "Onboarding")

struct APIKeySetupScreen: View {
    @EnvironmentObject var providerStore: ProviderStore
    @EnvironmentObject var router: Router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // State
    @State private var selectedProvider: APIProvider = .openai
    @State private var apiKey: String = ""
    @State private var modelName: String = APIProvider.openai.defaultModel
    @State private var displayName: String = ""
    @State private var customBaseURL: String = ""
    @State private var isSaving = false
    @State private var validationError: String?
    @State private var saveSuccess = false

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.paddingL) {
                // 1. Hero
                VStack(spacing: Metrics.paddingS) {
                    AssistantAvatar(size: 80)
                        .shadow(color: .auroraCyan.opacity(0.4), radius: 16)

                    Text("Connect your AI provider")
                        .font(.voxTitleLarge)
                        .kerning(0.2)

                    Text("VoxAI is completely free — your conversations are billed directly through your API Key.")
                        .font(.voxBodyMedium)
                        .foregroundStyle(.voxTextSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, Metrics.paddingS)

                // 2. Provider picker
                APIProviderPicker(
                    selected: $selectedProvider,
                    modelName: $modelName,
                    customBaseURL: $customBaseURL,
                    fetchModelsAsync: {
                        await LLMService.shared.fetchModels(provider: selectedProvider, apiKey: apiKey, baseURLString: customBaseURL)
                    }
                )
                .padding(.horizontal, -2)

                // 2b. First-time hint
                VStack(alignment: .leading, spacing: Metrics.paddingXS) {
                    Label("First time?", systemImage: "lightbulb.fill")
                        .font(.voxBodySmall.weight(.semibold))
                        .foregroundStyle(.auroraAmber)
                    Text("Get an API key from your AI provider (OpenAI, Anthropic, DeepSeek, or GLM), paste it below, and tap Save. VoxAI uses your key directly — no signup, no middleman.")
                        .font(.voxCaption)
                        .foregroundStyle(.voxTextSecondary)
                }
                .padding(Metrics.paddingS)
                .glassBackground(cornerRadius: Metrics.cardRadius)

                // 3. API Key input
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

                    // "How to get?" link
                    Link(destination: docURL(for: selectedProvider)) {
                        HStack(spacing: 4) {
                            Image(systemName: "questionmark.circle")
                            Text("How to get a \(selectedProvider.displayName) API Key?")
                        }
                        .font(.voxBodySmall)
                        .foregroundStyle(.auroraCyan)
                    }
                    .sensoryFeedback(.selection, trigger: selectedProvider)
                }

                // 4. Display name (optional)
                VStack(alignment: .leading, spacing: Metrics.paddingS) {
                    Label("Display Name (Optional)", systemImage: "tag")
                        .font(.voxBodyMedium.weight(.semibold))
                        .foregroundStyle(.voxTextSecondary)

                    TextField("", text: $displayName, prompt: Text("e.g. My \(selectedProvider.displayName)"))
                        .font(.voxBodyLarge)
                        .textFieldStyle(.plain)
                        .padding(Metrics.paddingS + 4)
                        .glassBackground(cornerRadius: Metrics.buttonRadius)
                }

                // 5. Error display
                if let err = validationError {
                    Label(err, systemImage: "exclamationmark.triangle.fill")
                        .font(.voxBodySmall)
                        .foregroundStyle(.auroraPink)
                        .padding(Metrics.paddingS)
                        .glassBackground(cornerRadius: Metrics.chipRadius, tint: .auroraPink)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                // 6. Save button
                Button {
                    Haptics.tap()
                    Task { await save() }
                } label: {
                    HStack(spacing: Metrics.paddingS) {
                        if isSaving {
                            ProgressView()
                                .tint(.white)
                        }
                        Text(isSaving ? "Verifying..." : "Save & Start")
                            .font(.voxBodyLarge.weight(.semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: Metrics.mainCTAHeight)
                }
                .buttonStyle(.plain)
                .background(
                    Capsule()
                        .fill(apiKey.isEmpty || isSaving ? AnyShapeStyle(.auroraMain.opacity(0.4)) : AnyShapeStyle(.auroraMain))
                )
                .disabled(apiKey.isEmpty || isSaving)
                .sensoryFeedback(.impact(weight: .medium), trigger: isSaving)
                .sensoryFeedback(.success, trigger: saveSuccess)

                // 7. Privacy promise
                Label {
                    Text("API Key is encrypted and stored via Apple Keychain, readable only on this device")
                        .font(.voxCaption)
                        .foregroundStyle(.voxTextTertiary)
                } icon: {
                    Image(systemName: "lock.shield.fill")
                        .foregroundStyle(.auroraTeal)
                }
                .frame(maxWidth: .infinity)

                // 8. Skip for mock/testing
                Button {
                    Haptics.tap()
                    setupMockProvider()
                } label: {
                    Text("Use Mock mode (for testing)")
                        .font(.voxBodySmall)
                        .foregroundStyle(.voxTextTertiary)
                        .underline()
                }
            }
            .padding(.horizontal, Metrics.padding)
            .padding(.bottom, Metrics.paddingXL)
        }
        .background(AuroraBackgroundPlaceholder())
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Set Up AI Provider")
        .navigationBarTitleDisplayMode(.inline)
        .animation(reduceMotion ? .none : .voxSpring, value: validationError)
        .animation(reduceMotion ? .none : .voxSpring, value: isSaving)
        .interactiveDismissDisabled(isSaving)
    }

    // MARK: - Save Flow

    private func save() async {
        isSaving = true
        validationError = nil

        // Validate custom URL is provided when required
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
            isActive: true,
            baseURLOverride: override
        )

        log.info("save: provider=\(self.selectedProvider.rawValue) override=\(override ?? "nil")")

        do {
            try providerStore.add(config)
            log.info("save: providerStore.add ok, id=\(config.id)")

            let ref = try await KeychainStore.shared.save(apiKey, for: config.id)
            log.info("save: keychain ref=\(ref)")

            config.apiKeyRef = ref
            try providerStore.update(config)

            try providerStore.setActive(config.id)
            log.info("save: setActive ok, navigating to conversationList")

            Haptics.success()
            withAnimation(.voxBouncy) {
                saveSuccess.toggle()
            }
            router.setRoot(.conversationList)
        } catch {
            log.error("save failed: \(error.localizedDescription)")
            validationError = error.localizedDescription
            Haptics.error()
        }

        isSaving = false
    }

    // MARK: - Mock Setup

    private func setupMockProvider() {
        let config = APIProviderConfig(
            provider: .mock,
            displayName: "Mock (Local Test)",
            apiKeyRef: "mock-ref",
            modelName: APIProvider.mock.defaultModel,
            isActive: true
        )
        do {
            try providerStore.add(config)
            try providerStore.setActive(config.id)
            Haptics.success()
            router.setRoot(.conversationList)
        } catch {
            validationError = error.localizedDescription
            Haptics.error()
        }
    }

    // MARK: - Doc URLs

    private func docURL(for provider: APIProvider) -> URL {
        switch provider {
        case .openai:
            return URL(string: "https://platform.openai.com/api-keys")!
        case .anthropic:
            return URL(string: "https://console.anthropic.com/settings/keys")!
        case .deepseek:
            return URL(string: "https://platform.deepseek.com/api_keys")!
        case .glm:
            return URL(string: "https://open.bigmodel.cn/usercenter/proj-mgmt/apikeys")!
        case .customOpenAI:
            return URL(string: "https://platform.openai.com/docs/api-reference")!
        case .customAnthropic:
            return URL(string: "https://docs.anthropic.com/en/api/getting-started")!
        case .mock:
            return URL(string: "https://example.com")!
        }
    }
}

#Preview {
    NavigationStack {
        APIKeySetupScreen()
    }
    .preferredColorScheme(.dark)
}
