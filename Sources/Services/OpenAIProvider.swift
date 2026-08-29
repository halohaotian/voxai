import Foundation
import os

/// OpenAI 兼容的 LLM Provider。
/// 支持 OpenAI / DeepSeek / GLM 等使用相同 chat/completions 接口的服务。
class OpenAIProvider: LLMProviding, @unchecked Sendable {
    let endpoint: URL
    let modelsEndpoint: URL

    init(endpoint: URL = URL(string: "https://api.openai.com/v1/chat/completions")!) {
        self.endpoint = endpoint
        // Derive /v1/models from the /v1/chat/completions endpoint.
        // Works for OpenAI, DeepSeek, GLM, and custom base URLs.
        let base = endpoint.deletingLastPathComponent().deletingLastPathComponent() // strip "chat/completions"
        self.modelsEndpoint = base.appendingPathComponent("models")
    }

    /// Initialize with explicit endpoint + models endpoint (used by custom URL flow).
    init(endpoint: URL, modelsEndpoint: URL) {
        self.endpoint = endpoint
        self.modelsEndpoint = modelsEndpoint
    }

    static let log = Logger(subsystem: "com.tenx.voxai", category: "OpenAIProvider-models")

    /// Resolve chat/completions + models endpoints from a user-supplied URL base.
    /// Accepts:
    ///   - ".../v1"               → ".../v1/chat/completions" + ".../v1/models"
    ///   - ".../v1/chat/completions" → as-is + derived models
    ///   - ".../v1/"              → trimmed, same as above
    /// Returns nil if the input is empty or malformed.
    static func resolveEndpoints(baseURLString: String?) -> (endpoint: URL, modelsEndpoint: URL)? {
        var trimmed = (baseURLString ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        while trimmed.hasSuffix("/") { trimmed.removeLast() }
        guard !trimmed.isEmpty else { return nil }

        // Normalize: if user passed full chat/completions URL, derive models from it.
        if trimmed.hasSuffix("/chat/completions") {
            guard let endpoint = URL(string: trimmed) else { return nil }
            let base = String(trimmed.dropLast("/chat/completions".count))
            guard let modelsEndpoint = URL(string: base + "/models") else { return nil }
            return (endpoint, modelsEndpoint)
        }
        // Otherwise treat as base and append paths.
        guard let endpoint = URL(string: trimmed + "/chat/completions"),
              let modelsEndpoint = URL(string: trimmed + "/models") else {
            return nil
        }
        return (endpoint, modelsEndpoint)
    }

    /// Fetch the provider's currently-available model list.
    /// Falls back to a built-in list on any error.
    func fetchModels(apiKey: String) async -> [String] {
        let fallback = APIProvider.openai.suggestedModels
        do {
            var request = URLRequest(url: modelsEndpoint)
            request.httpMethod = "GET"
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")

            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? -1
                Self.log.error("fetchModels HTTP \(code)")
                return fallback
            }

            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let dataArray = json["data"] as? [[String: Any]] else {
                Self.log.error("fetchModels: unexpected JSON shape")
                return fallback
            }

            let allIds = dataArray.compactMap { $0["id"] as? String }
            // Permissive filter: keep known chat model prefixes but don't over-filter.
            let chatIds = allIds.filter { id in
                let lower = id.lowercased()
                return lower.contains("gpt")
                    || lower.contains("o1")
                    || lower.contains("o3")
                    || lower.contains("o4")
                    || lower.contains("deepseek")
                    || lower.contains("glm")
                    || lower.contains("chat")
                    || lower.contains("reason")
            }
            let result = (chatIds.isEmpty ? allIds : chatIds).sorted()
            Self.log.info("fetchModels: got \(result.count) models")
            return result
        } catch {
            Self.log.error("fetchModels error: \(error.localizedDescription)")
            return fallback
        }
    }

    func stream(messages: [Message], apiKey: String, model: String, tools: [ToolDefinition]?) -> AsyncThrowingStream<MessageChunk, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    var request = URLRequest(url: endpoint)
                    request.httpMethod = "POST"
                    request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
                    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    request.setValue("text/event-stream", forHTTPHeaderField: "Accept")

                    var body: [String: Any] = [
                        "model": model,
                        "messages": Self.buildMessagesPayload(messages),
                        "stream": true
                    ]

                    if let tools, !tools.isEmpty {
                        body["tools"] = Self.buildToolsPayload(tools)
                    }

                    request.httpBody = try JSONSerialization.data(withJSONObject: body)

                    let (bytes, response) = try await URLSession.shared.bytes(for: request)

                    if let httpResponse = response as? HTTPURLResponse,
                       !(200...299).contains(httpResponse.statusCode) {
                        // 尝试读取错误 body
                        var errorBody = ""
                        for try await line in bytes.lines {
                            errorBody += line
                        }
                        continuation.finish(throwing: VoxAIError.api(statusCode: httpResponse.statusCode, body: errorBody))
                        return
                    }

                    // Reasoning-capable models (GLM-4.5, DeepSeek-Reasoner, o1, etc) emit
                    // `reasoning_content` first, then `content`. We intentionally DO NOT
                    // surface reasoning to the UI — the user only sees the final answer.
                    // Tool calls are still emitted as soon as they arrive.

                    for try await line in bytes.lines {
                        if Task.isCancelled { throw VoxAIError.cancelled }

                        guard line.hasPrefix("data: ") else { continue }
                        let data = String(line.dropFirst(6))

                        if data == "[DONE]" {
                            continuation.yield(MessageChunk(delta: "", toolCalls: nil, isFinal: true, finishReason: "stop"))
                            break
                        }

                        guard let jsonData = data.data(using: .utf8),
                              let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] else {
                            continue
                        }

                        let choices = json["choices"] as? [[String: Any]] ?? []
                        guard let firstChoice = choices.first else { continue }

                        let delta = firstChoice["delta"] as? [String: Any] ?? [:]
                        // Only surface final `content` — ignore `reasoning_content` entirely.
                        let content = delta["content"] as? String ?? ""

                        var finishReason: String?
                        if let fr = firstChoice["finish_reason"] as? String {
                            finishReason = fr
                        }

                        // 检查 tool_calls
                        var toolCalls: [ToolCall]? = nil
                        if let rawToolCalls = delta["tool_calls"] as? [[String: Any]] {
                            toolCalls = rawToolCalls.compactMap { tc in
                                guard let id = tc["id"] as? String,
                                      let function = tc["function"] as? [String: Any],
                                      let name = function["name"] as? String else {
                                    return nil
                                }
                                let args = function["arguments"] as? String ?? "{}"
                                // 尝试解析 arguments JSON 为 [String: String]
                                var parsedArgs: [String: String] = [:]
                                if let argsData = args.data(using: .utf8),
                                   let argsDict = try? JSONSerialization.jsonObject(with: argsData) as? [String: Any] {
                                    for (k, v) in argsDict {
                                        parsedArgs[k] = String(describing: v)
                                    }
                                }
                                let toolName = ToolName(rawValue: name) ?? .calculator
                                return ToolCall(id: UUID(), name: toolName, arguments: parsedArgs, result: nil, status: .pending)
                            }
                        }

                        // Only emit content + toolCalls. Reasoning is dropped — user sees
                        // a clean streaming response without thinking process noise.
                        if !content.isEmpty || toolCalls != nil {
                            let isFinal = finishReason != nil
                            continuation.yield(MessageChunk(delta: content, toolCalls: toolCalls, isFinal: isFinal, finishReason: finishReason))
                        }
                    }

                    continuation.finish()
                } catch let error as VoxAIError {
                    continuation.finish(throwing: error)
                } catch let error as URLError {
                    continuation.finish(throwing: VoxAIError.network(error))
                } catch is CancellationError {
                    continuation.finish(throwing: VoxAIError.cancelled)
                } catch {
                    continuation.finish(throwing: VoxAIError.decoding(error))
                }
            }

            continuation.onTermination = { @Sendable _ in
                task.cancel()
            }
        }
    }

    func validate(apiKey: String, model: String) async throws -> Bool {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model": model,
            "messages": [["role": "user", "content": "hi"]],
            "max_tokens": 1
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                return (200...299).contains(httpResponse.statusCode)
            }
            return false
        } catch let error as URLError {
            throw VoxAIError.network(error)
        }
    }

    // MARK: - Helpers

    static func buildMessagesPayload(_ messages: [Message]) -> [[String: Any]] {
        messages.map { msg in
            ["role": msg.role.rawValue, "content": msg.content]
        }
    }

    static func buildToolsPayload(_ tools: [ToolDefinition]) -> [[String: Any]] {
        tools.map { tool in
            [
                "type": "function",
                "function": [
                    "name": tool.name,
                    "description": tool.description,
                    "parameters": [
                        "type": "object",
                        "properties": tool.parameters.reduce(into: [String: Any]()) { dict, pair in
                            dict[pair.key] = ["type": pair.value, "description": ""]
                        }
                    ]
                ]
            ]
        }
    }
}
