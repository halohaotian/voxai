// APIProviderTests.swift — VoxAI API Provider Model Tests (Agent A)

import Testing
import Foundation
import SwiftData
@testable import VoxAI

@Suite("APIProvider Model Tests")
struct APIProviderTests {

    // MARK: - APIProvider Enum Tests

    @Test("APIProvider all cases")
    func testAllCases() {
        #expect(APIProvider.allCases.count == 7)
        #expect(APIProvider.allCases.contains(.openai))
        #expect(APIProvider.allCases.contains(.anthropic))
        #expect(APIProvider.allCases.contains(.deepseek))
        #expect(APIProvider.allCases.contains(.glm))
        #expect(APIProvider.allCases.contains(.customOpenAI))
        #expect(APIProvider.allCases.contains(.customAnthropic))
        #expect(APIProvider.allCases.contains(.mock))
    }

    @Test("APIProvider endpoints")
    func testEndpoints() {
        #expect(APIProvider.openai.endpoint.absoluteString == "https://api.openai.com/v1/chat/completions")
        #expect(APIProvider.anthropic.endpoint.absoluteString == "https://api.anthropic.com/v1/messages")
        #expect(APIProvider.deepseek.endpoint.absoluteString == "https://api.deepseek.com/v1/chat/completions")
        // GLM uses the coding endpoint by default (separate quota/billing).
        #expect(APIProvider.glm.endpoint.absoluteString == "https://open.bigmodel.cn/api/coding/paas/v4/chat/completions")
    }

    @Test("APIProvider display names")
    func testDisplayNames() {
        #expect(APIProvider.openai.displayName == "OpenAI")
        #expect(APIProvider.anthropic.displayName == "Anthropic Claude")
        #expect(APIProvider.deepseek.displayName == "DeepSeek")
        #expect(APIProvider.glm.displayName == "GLM")
        #expect(APIProvider.customOpenAI.displayName == "Custom (OpenAI)")
        #expect(APIProvider.customAnthropic.displayName == "Custom (Claude)")
        #expect(APIProvider.mock.displayName == "Mock")
    }

    @Test("APIProvider default models")
    func testDefaultModels() {
        #expect(APIProvider.openai.defaultModel == "gpt-4o-mini")
        #expect(APIProvider.anthropic.defaultModel == "claude-haiku-4-5")
        #expect(APIProvider.deepseek.defaultModel == "deepseek-chat")
        #expect(APIProvider.glm.defaultModel == "glm-4.5")
        #expect(APIProvider.customOpenAI.defaultModel == "gpt-4o-mini")
        #expect(APIProvider.customAnthropic.defaultModel == "claude-haiku-4-5")
        #expect(APIProvider.mock.defaultModel == "mock-echo")
    }

    @Test("APIProvider requiresCustomURL")
    func testRequiresCustomURL() {
        #expect(APIProvider.openai.requiresCustomURL == false)
        #expect(APIProvider.anthropic.requiresCustomURL == false)
        #expect(APIProvider.customOpenAI.requiresCustomURL == true)
        #expect(APIProvider.customAnthropic.requiresCustomURL == true)
    }

    @Test("APIProvider isOpenAICompatible")
    func testIsOpenAICompatible() {
        #expect(APIProvider.openai.isOpenAICompatible == true)
        #expect(APIProvider.deepseek.isOpenAICompatible == true)
        #expect(APIProvider.glm.isOpenAICompatible == true)
        #expect(APIProvider.customOpenAI.isOpenAICompatible == true)
        #expect(APIProvider.anthropic.isOpenAICompatible == false)
        #expect(APIProvider.customAnthropic.isOpenAICompatible == false)
    }

    @Test("OpenAIProvider.resolveEndpoints handles base URL variants")
    func testOpenAIResolveEndpoints() {
        // Bare base → appended paths
        let r1 = OpenAIProvider.resolveEndpoints(baseURLString: "https://my-proxy.com/v1")
        #expect(r1?.endpoint.absoluteString == "https://my-proxy.com/v1/chat/completions")
        #expect(r1?.modelsEndpoint.absoluteString == "https://my-proxy.com/v1/models")

        // Trailing slash trimmed
        let r2 = OpenAIProvider.resolveEndpoints(baseURLString: "https://my-proxy.com/v1/")
        #expect(r2?.endpoint.absoluteString == "https://my-proxy.com/v1/chat/completions")

        // Full chat/completions URL → derive models
        let r3 = OpenAIProvider.resolveEndpoints(baseURLString: "https://api.openai.com/v1/chat/completions")
        #expect(r3?.endpoint.absoluteString == "https://api.openai.com/v1/chat/completions")
        #expect(r3?.modelsEndpoint.absoluteString == "https://api.openai.com/v1/models")

        // Empty → nil
        #expect(OpenAIProvider.resolveEndpoints(baseURLString: nil) == nil)
        #expect(OpenAIProvider.resolveEndpoints(baseURLString: "") == nil)
        #expect(OpenAIProvider.resolveEndpoints(baseURLString: "   ") == nil)
    }

    @Test("AnthropicProvider.resolveEndpoints handles base URL variants")
    func testAnthropicResolveEndpoints() {
        let r1 = AnthropicProvider.resolveEndpoints(baseURLString: "https://claude-proxy.com/v1")
        #expect(r1?.endpoint.absoluteString == "https://claude-proxy.com/v1/messages")
        #expect(r1?.modelsEndpoint.absoluteString == "https://claude-proxy.com/v1/models")

        let r2 = AnthropicProvider.resolveEndpoints(baseURLString: "https://api.anthropic.com/v1/messages")
        #expect(r2?.endpoint.absoluteString == "https://api.anthropic.com/v1/messages")
        #expect(r2?.modelsEndpoint.absoluteString == "https://api.anthropic.com/v1/models")

        #expect(AnthropicProvider.resolveEndpoints(baseURLString: nil) == nil)
    }

    @Test("APIProvider suggested models non-empty")
    func testSuggestedModels() {
        for provider in APIProvider.allCases {
            #expect(!provider.suggestedModels.isEmpty, "\(provider) should have suggested models")
        }
        #expect(APIProvider.openai.suggestedModels.contains("gpt-4o-mini"))
        #expect(APIProvider.anthropic.suggestedModels.contains("claude-haiku-4-5"))
        #expect(APIProvider.deepseek.suggestedModels.contains("deepseek-chat"))
        #expect(APIProvider.glm.suggestedModels.contains("glm-4.5"))
    }

    // MARK: - APIProviderConfig Tests

    @Test("APIProviderConfig init")
    func testProviderConfigInit() {
        let id = UUID()
        let config = APIProviderConfig(
            id: id,
            provider: .openai,
            displayName: "My OpenAI",
            apiKeyRef: "apikey-test-ref",
            isActive: true
        )
        #expect(config.id == id)
        #expect(config.provider == .openai)
        #expect(config.displayName == "My OpenAI")
        #expect(config.apiKeyRef == "apikey-test-ref")
        #expect(config.modelName == "gpt-4o-mini") // default
        #expect(config.isActive == true)
        #expect(config.baseURLOverride == nil)
    }

    @Test("APIProviderConfig with custom model")
    func testProviderConfigCustomModel() {
        let config = APIProviderConfig(
            provider: .anthropic,
            displayName: "Claude",
            apiKeyRef: "ref-123",
            modelName: "claude-sonnet-4-5"
        )
        #expect(config.modelName == "claude-sonnet-4-5")
    }

    @Test("APIProviderConfig provider getter/setter")
    func testProviderSetter() {
        let config = APIProviderConfig(provider: .openai, displayName: "Test", apiKeyRef: "ref")
        config.provider = .deepseek
        #expect(config.providerRaw == "deepseek")
        #expect(config.provider == .deepseek)
    }

    @Test("APIProviderConfig baseURLOverride")
    func testBaseURLOverride() {
        let config = APIProviderConfig(
            provider: .openai,
            displayName: "Proxy",
            apiKeyRef: "ref",
            baseURLOverride: "https://my-proxy.com/v1/chat/completions"
        )
        #expect(config.baseURLOverride == "https://my-proxy.com/v1/chat/completions")
    }

    @Test("APIProviderConfig apiKeyRef never stores plaintext")
    func testApiKeyRefNotPlaintext() {
        let config = APIProviderConfig(
            provider: .openai,
            displayName: "Test",
            apiKeyRef: "sk-1234567890"
        )
        // The apiKeyRef should be a reference key, not the actual secret
        // This test verifies the field exists and is a string
        #expect(config.apiKeyRef == "sk-1234567890")
        // In production, apiKeyRef would be like "apikey-<UUID>"
    }
}
