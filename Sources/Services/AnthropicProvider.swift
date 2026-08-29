import Foundation
import os

/// Anthropic Claude Provider。
/// system 角色单独传 system 参数，不在 messages 数组中。
/// SSE 事件类型：content_block_delta (delta.text), message_stop。
class AnthropicProvider: LLMProviding, @unchecked Sendable {
    let endpoint: URL
    let modelsEndpoint: URL

    init() {
        self.endpoint = URL(string: "https://api.anthropic.com/v1/messages")!
        self.modelsEndpoint = URL(string: "https://api.anthropic.com/v1/models")!
    }

    /// Initialize with explicit endpoints (used by custom URL flow).
    init(endpoint: URL, modelsEndpoint: URL) {
        self.endpoint = endpoint
        self.modelsEndpoint = modelsEndpoint
    }

    /// Resolve messages + models endpoints from a user-supplied URL base.
    /// Accepts:
    ///   - ".../v1"          → ".../v1/messages" + ".../v1/models"
    ///   - ".../v1/messages" → as-is + derived models
    ///   - ".../v1/"         → trimmed, same as above
    static func resolveEndpoints(baseURLString: String?) -> (endpoint: URL, modelsEndpoint: URL)? {
        var trimmed = (baseURLString ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        while trimmed.hasSuffix("/") { trimmed.removeLast() }
        guard !trimmed.isEmpty else { return nil }

        if trimmed.hasSuffix("/messages") {
            guard let endpoint = URL(string: trimmed) else { return nil }
            let base = String(trimmed.dropLast("/messages".count))
            guard let modelsEndpoint = URL(string: base + "/models") else { return nil }
            return (endpoint, modelsEndpoint)
        }
        guard let endpoint = URL(string: trimmed + "/messages"),
              let modelsEndpoint = URL(string: trimmed + "/models") else {
            return nil
        }
        return (endpoint, modelsEndpoint)
    }

    private static let log = Logger(subsystem: "com.tenx.voxai", category: "AnthropicProvider-models")

    /// Fetch the provider's currently-available model list.
    /// Falls back to a built-in list on any error.
    func fetchModels(apiKey: String) async -> [String] {
        let fallback = APIProvider.anthropic.suggestedModels
        do {
            var request = URLRequest(url: modelsEndpoint)
            request.httpMethod = "GET"
            request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
            request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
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

            let ids = dataArray.compactMap { $0["id"] as? String }.sorted()
            Self.log.info("fetchModels: got \(ids.count) models")
            return ids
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
                    request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
                    request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
                    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    request.setValue("text/event-stream", forHTTPHeaderField: "Accept")

                    // 提取 system 消息
                    let systemMessages = messages.filter { $0.role == .system }
                    let systemText = systemMessages.map { $0.content }.joined(separator: "\n")

                    // 非 system 消息用于 messages 数组
                    let nonSystemMessages = messages.filter { $0.role != .system }

                    var body: [String: Any] = [
                        "model": model,
                        "max_tokens": 4096,
                        "messages": Self.buildMessagesPayload(nonSystemMessages),
                        "stream": true
                    ]

                    if !systemText.isEmpty {
                        body["system"] = systemText
                    }

                    if let tools, !tools.isEmpty {
                        body["tools"] = Self.buildToolsPayload(tools)
                    }

                    request.httpBody = try JSONSerialization.data(withJSONObject: body)

                    let (bytes, response) = try await URLSession.shared.bytes(for: request)

                    if let httpResponse = response as? HTTPURLResponse,
                       !(200...299).contains(httpResponse.statusCode) {
                        var errorBody = ""
                        for try await line in bytes.lines {
                            errorBody += line
                        }
                        continuation.finish(throwing: VoxAIError.api(statusCode: httpResponse.statusCode, body: errorBody))
                        return
                    }

                    var currentEventType = ""

                    for try await line in bytes.lines {
                        if Task.isCancelled { throw VoxAIError.cancelled }

                        // SSE event 行
                        if line.hasPrefix("event: ") {
                            currentEventType = String(line.dropFirst(7))
                            continue
                        }

                        // SSE data 行
                        guard line.hasPrefix("data: ") else { continue }
                        let data = String(line.dropFirst(6))

                        guard let jsonData = data.data(using: .utf8),
                              let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] else {
                            continue
                        }

                        switch currentEventType {
                        case "content_block_delta":
                            if let delta = json["delta"] as? [String: Any],
                               let text = delta["text"] as? String {
                                continuation.yield(MessageChunk(delta: text, toolCalls: nil, isFinal: false, finishReason: nil))
                            }
                            // tool_use input delta
                            if let delta = json["delta"] as? [String: Any],
                               delta["type"] as? String == "input_json_delta",
                               let partialJson = delta["partial_json"] as? String {
                                // 简化处理：暂不增量构建 tool call
                                _ = partialJson
                            }

                        case "message_delta":
                            if let delta = json["delta"] as? [String: Any],
                               let stopReason = delta["stop_reason"] as? String {
                                continuation.yield(MessageChunk(delta: "", toolCalls: nil, isFinal: true, finishReason: stopReason))
                            }

                        case "message_stop":
                            continuation.yield(MessageChunk(delta: "", toolCalls: nil, isFinal: true, finishReason: "stop"))
                            break

                        default:
                            break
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
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 1,
            "messages": [["role": "user", "content": "hi"]]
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
                "name": tool.name,
                "description": tool.description,
                "input_schema": [
                    "type": "object",
                    "properties": tool.parameters.reduce(into: [String: Any]()) { dict, pair in
                        dict[pair.key] = ["type": pair.value]
                    }
                ]
            ]
        }
    }
}
