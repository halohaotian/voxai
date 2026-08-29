import Foundation
import os

// MARK: - LLMProviding 协议

/// LLM 提供商协议。所有 provider 实现此协议。
protocol LLMProviding: Sendable {
    /// 流式发送消息，返回 MessageChunk 流。
    func stream(messages: [Message], apiKey: String, model: String, tools: [ToolDefinition]?) -> AsyncThrowingStream<MessageChunk, Error>

    /// 验证 API Key 是否有效。
    func validate(apiKey: String, model: String) async throws -> Bool
}

// MARK: - LLMService

/// 统一 LLM 调用入口。根据 APIProvider 枚举分派到具体 provider。
actor LLMService {
    static let shared = LLMService()
    private let log = Logger(subsystem: "com.tenx.voxai", category: "LLMService")

    private var currentTask: Task<Void, Never>?

    /// 发送消息并流式接收响应。
    func stream(messages: [Message], provider: APIProviderConfig) -> AsyncThrowingStream<MessageChunk, Error> {
        // Synchronously cancel any in-flight task on the actor before starting a new one.
        // NB: Must NOT use the nonisolated cancel() helper here — it schedules a Task hop
        // that can execute AFTER the new stream task is created, cancelling the wrong task.
        currentTask?.cancel()
        currentTask = nil

        return AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let llmProvider = Self.makeProvider(for: provider)

                    // Mock provider 不需要 apiKey
                    if provider.provider == .mock {
                        let stream = llmProvider.stream(
                            messages: messages,
                            apiKey: "",
                            model: provider.modelName,
                            tools: nil
                        )
                        for try await chunk in stream {
                            if Task.isCancelled { throw VoxAIError.cancelled }
                            continuation.yield(chunk)
                        }
                        continuation.finish()
                        return
                    }

                    // 从 Keychain 取 API Key
                    let apiKey: String
                    do {
                        apiKey = try await KeychainStore.shared.read(ref: provider.apiKeyRef)
                    } catch {
                        #if DEBUG
                        // Test hook: launch arg --api-key <key> bypasses Keychain for sim/device testing
                        if let idx = ProcessInfo.processInfo.arguments.firstIndex(of: "--api-key"),
                           idx + 1 < ProcessInfo.processInfo.arguments.count {
                            apiKey = ProcessInfo.processInfo.arguments[idx + 1]
                            log.info("using launch-arg api key (DEBUG bypass)")
                        } else {
                            continuation.finish(throwing: error is VoxAIError ? error : VoxAIError.apiKeyMissing)
                            return
                        }
                        #else
                        continuation.finish(throwing: error is VoxAIError ? error : VoxAIError.apiKeyMissing)
                        return
                        #endif
                    }

                    let stream = llmProvider.stream(
                        messages: messages,
                        apiKey: apiKey,
                        model: provider.modelName,
                        tools: ToolExecutor.availableTools
                    )

                    for try await chunk in stream {
                        if Task.isCancelled { throw VoxAIError.cancelled }
                        continuation.yield(chunk)
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: Self.wrapError(error))
                }
            }
            self.currentTask = task

            // 当外部取消 continuation 时，取消 task
            continuation.onTermination = { @Sendable _ in
                task.cancel()
            }
        }
    }

    /// 取消当前进行中的 stream。
    nonisolated func cancel() {
        Task { await Self.shared.cancelInternal() }
    }

    private func cancelInternal() {
        currentTask?.cancel()
        currentTask = nil
    }

    /// 验证 provider 配置是否可用。
    func validate(provider: APIProviderConfig) async throws -> Bool {
        let llmProvider = Self.makeProvider(for: provider)

        if provider.provider == .mock {
            return try await llmProvider.validate(apiKey: "", model: provider.modelName)
        }

        let apiKey: String
        do {
            apiKey = try await KeychainStore.shared.read(ref: provider.apiKeyRef)
        } catch {
            throw VoxAIError.apiKeyMissing
        }

        return try await llmProvider.validate(apiKey: apiKey, model: provider.modelName)
    }

    // MARK: - Model Fetching

    /// Fetch the current model list for a saved provider config (reads key from Keychain).
    func fetchModels(for provider: APIProviderConfig) async -> [String] {
        if provider.provider == .mock {
            return APIProvider.mock.suggestedModels
        }
        let apiKey: String
        do {
            apiKey = try await KeychainStore.shared.read(ref: provider.apiKeyRef)
        } catch {
            return provider.provider.suggestedModels
        }
        return await fetchModels(provider: provider.provider, apiKey: apiKey, baseURLString: provider.baseURLOverride)
    }

    /// Fetch the current model list for a provider using a raw API key.
    /// `baseURLString` is optional; when provided it overrides the provider's default endpoint.
    nonisolated func fetchModels(provider: APIProvider, apiKey: String, baseURLString: String? = nil) async -> [String] {
        switch provider {
        case .openai, .customOpenAI:
            if let endpoints = OpenAIProvider.resolveEndpoints(baseURLString: baseURLString) {
                return await OpenAIProvider(endpoint: endpoints.endpoint, modelsEndpoint: endpoints.modelsEndpoint).fetchModels(apiKey: apiKey)
            }
            return await OpenAIProvider().fetchModels(apiKey: apiKey)
        case .anthropic, .customAnthropic:
            if let endpoints = AnthropicProvider.resolveEndpoints(baseURLString: baseURLString) {
                return await AnthropicProvider(endpoint: endpoints.endpoint, modelsEndpoint: endpoints.modelsEndpoint).fetchModels(apiKey: apiKey)
            }
            return await AnthropicProvider().fetchModels(apiKey: apiKey)
        case .deepseek:
            if let endpoints = OpenAIProvider.resolveEndpoints(baseURLString: baseURLString) {
                return await OpenAIProvider(endpoint: endpoints.endpoint, modelsEndpoint: endpoints.modelsEndpoint).fetchModels(apiKey: apiKey)
            }
            return await DeepSeekProvider().fetchModels(apiKey: apiKey)
        case .glm:
            if let endpoints = OpenAIProvider.resolveEndpoints(baseURLString: baseURLString) {
                return await OpenAIProvider(endpoint: endpoints.endpoint, modelsEndpoint: endpoints.modelsEndpoint).fetchModels(apiKey: apiKey)
            }
            return await GLMProvider().fetchModels(apiKey: apiKey)
        case .mock:
            return APIProvider.mock.suggestedModels
        }
    }

    // MARK: - Private

    private static func makeProvider(for config: APIProviderConfig) -> any LLMProviding {
        let provider = config.provider
        let override = config.baseURLOverride?.trimmingCharacters(in: .whitespacesAndNewlines)
        switch provider {
        case .openai:
            if let override, !override.isEmpty,
               let endpoints = OpenAIProvider.resolveEndpoints(baseURLString: override) {
                return OpenAIProvider(endpoint: endpoints.endpoint, modelsEndpoint: endpoints.modelsEndpoint)
            }
            return OpenAIProvider()
        case .anthropic:
            if let override, !override.isEmpty,
               let endpoints = AnthropicProvider.resolveEndpoints(baseURLString: override) {
                return AnthropicProvider(endpoint: endpoints.endpoint, modelsEndpoint: endpoints.modelsEndpoint)
            }
            return AnthropicProvider()
        case .deepseek:
            if let override, !override.isEmpty,
               let endpoints = OpenAIProvider.resolveEndpoints(baseURLString: override) {
                return OpenAIProvider(endpoint: endpoints.endpoint, modelsEndpoint: endpoints.modelsEndpoint)
            }
            return DeepSeekProvider()
        case .glm:
            if let override, !override.isEmpty,
               let endpoints = OpenAIProvider.resolveEndpoints(baseURLString: override) {
                return OpenAIProvider(endpoint: endpoints.endpoint, modelsEndpoint: endpoints.modelsEndpoint)
            }
            return GLMProvider()
        case .customOpenAI:
            // Requires URL base; fall back to default endpoint if missing (will likely error,
            // but better than crashing).
            let endpoints = OpenAIProvider.resolveEndpoints(baseURLString: override)
                ?? (endpoint: URL(string: "https://api.openai.com/v1/chat/completions")!,
                    modelsEndpoint: URL(string: "https://api.openai.com/v1/models")!)
            return OpenAIProvider(endpoint: endpoints.endpoint, modelsEndpoint: endpoints.modelsEndpoint)
        case .customAnthropic:
            let endpoints = AnthropicProvider.resolveEndpoints(baseURLString: override)
                ?? (endpoint: URL(string: "https://api.anthropic.com/v1/messages")!,
                    modelsEndpoint: URL(string: "https://api.anthropic.com/v1/models")!)
            return AnthropicProvider(endpoint: endpoints.endpoint, modelsEndpoint: endpoints.modelsEndpoint)
        case .mock:
            return MockLLMProvider()
        }
    }

    private static func wrapError(_ error: Error) -> Error {
        if let voxaiError = error as? VoxAIError {
            return voxaiError
        }
        if let urlError = error as? URLError {
            return VoxAIError.network(urlError)
        }
        if error is CancellationError {
            return VoxAIError.cancelled
        }
        if case .cancelled = error as? VoxAIError {
            return VoxAIError.cancelled
        }
        return error
    }
}
