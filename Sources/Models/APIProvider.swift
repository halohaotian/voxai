// APIProvider.swift — VoxAI API Provider Model (Agent A)
// Owned by agent-A. Do not modify outside Models/Persistence scope.

import Foundation
import SwiftData

// MARK: - APIProvider

/// Supported LLM provider endpoints.
enum APIProvider: String, Codable, Sendable, CaseIterable {
    case openai
    case anthropic
    case deepseek
    case glm
    case customOpenAI
    case customAnthropic
    case mock

    /// API endpoint URL for this provider.
    /// Note: For `.customOpenAI` / `.customAnthropic`, this is a placeholder —
    /// the real endpoint comes from `APIProviderConfig.baseURLOverride`.
    var endpoint: URL {
        switch self {
        case .openai:
            return URL(string: "https://api.openai.com/v1/chat/completions")!
        case .anthropic:
            return URL(string: "https://api.anthropic.com/v1/messages")!
        case .deepseek:
            return URL(string: "https://api.deepseek.com/v1/chat/completions")!
        case .glm:
            // Use Z.ai coding endpoint by default — it has separate quota/billing from the
            // standard paas endpoint and works with the same API key. Overrideable per-config.
            return URL(string: "https://open.bigmodel.cn/api/coding/paas/v4/chat/completions")!
        case .customOpenAI:
            // Placeholder; real endpoint resolved from baseURLOverride at call time.
            return URL(string: "https://api.example.com/v1/chat/completions")!
        case .customAnthropic:
            return URL(string: "https://api.example.com/v1/messages")!
        case .mock:
            return URL(string: "https://localhost/mock")!
        }
    }

    /// Human-readable display name.
    var displayName: String {
        switch self {
        case .openai:           return "OpenAI"
        case .anthropic:        return "Anthropic Claude"
        case .deepseek:         return "DeepSeek"
        case .glm:              return "GLM"
        case .customOpenAI:     return "Custom (OpenAI)"
        case .customAnthropic:  return "Custom (Claude)"
        case .mock:             return "Mock"
        }
    }

    /// Default model identifier for this provider.
    var defaultModel: String {
        switch self {
        case .openai:           return "gpt-4o-mini"
        case .anthropic:        return "claude-haiku-4-5"
        case .deepseek:         return "deepseek-chat"
        case .glm:              return "glm-4.5"
        case .customOpenAI:     return "gpt-4o-mini"
        case .customAnthropic:  return "claude-haiku-4-5"
        case .mock:             return "mock-echo"
        }
    }

    /// Suggested models for user selection.
    var suggestedModels: [String] {
        switch self {
        case .openai:
            return ["gpt-4o-mini", "gpt-4o", "gpt-4-turbo", "o1-mini"]
        case .anthropic:
            return ["claude-haiku-4-5", "claude-sonnet-4-5", "claude-opus-4"]
        case .deepseek:
            return ["deepseek-chat", "deepseek-reasoner"]
        case .glm:
            return ["glm-4.5", "glm-4-air", "glm-4-flash"]
        case .customOpenAI:
            // Common defaults user can override.
            return ["gpt-4o-mini", "gpt-4o", "gpt-3.5-turbo"]
        case .customAnthropic:
            return ["claude-haiku-4-5", "claude-sonnet-4-5"]
        case .mock:
            return ["mock-echo"]
        }
    }

    /// Whether this provider requires a user-supplied URL base.
    var requiresCustomURL: Bool {
        switch self {
        case .customOpenAI, .customAnthropic: return true
        default: return false
        }
    }

    /// Whether this provider speaks the OpenAI chat/completions protocol.
    var isOpenAICompatible: Bool {
        switch self {
        case .openai, .deepseek, .glm, .customOpenAI: return true
        case .anthropic, .customAnthropic, .mock: return false
        }
    }
}

// MARK: - APIProviderConfig

/// User-configured LLM provider instance.
/// API Key is stored in Keychain via apiKeyRef — never stored as plaintext here.
@Model
final class APIProviderConfig {
    /// Unique identifier.
    @Attribute(.unique) var id: UUID

    /// Raw value of APIProvider enum.
    var providerRaw: String

    /// User-facing display name (e.g. "我的 OpenAI").
    var displayName: String

    /// Keychain key reference — NOT the plaintext API key.
    var apiKeyRef: String

    /// Model identifier (e.g. "gpt-4o-mini").
    var modelName: String

    /// Whether this provider is currently active.
    var isActive: Bool

    /// Optional custom endpoint URL for proxy / compatible gateways.
    var baseURLOverride: String?

    // MARK: Computed Properties

    var provider: APIProvider {
        get { APIProvider(rawValue: providerRaw) ?? .mock }
        set { providerRaw = newValue.rawValue }
    }

    // MARK: Init

    init(
        id: UUID = UUID(),
        provider: APIProvider,
        displayName: String,
        apiKeyRef: String,
        modelName: String? = nil,
        isActive: Bool = false,
        baseURLOverride: String? = nil
    ) {
        self.id = id
        self.providerRaw = provider.rawValue
        self.displayName = displayName
        self.apiKeyRef = apiKeyRef
        self.modelName = modelName ?? provider.defaultModel
        self.isActive = isActive
        self.baseURLOverride = baseURLOverride
    }
}
