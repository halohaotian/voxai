// Types.swift — VoxAI 共享类型（Wave 1 主会话预写，chmod 444 锁定）
// 所有 agent 只读，禁止修改

import Foundation

// MARK: - VoxAIError

/// 统一错误类型。所有 service 必须包装错误为 VoxAIError。
enum VoxAIError: LocalizedError, Sendable {
    case noActiveProvider
    case apiKeyMissing
    case network(URLError)
    case api(statusCode: Int, body: String)
    case decoding(Error)
    case speechDenied
    case microphoneDenied
    case toolExecutionFailed(name: String, message: String)
    case cancelled
    case invalidConfiguration(String)
    case persistence(Error)

    var errorDescription: String? {
        switch self {
        case .noActiveProvider: return "No AI provider configured. Add an API key in Settings."
        case .apiKeyMissing:    return "API key missing. Add it in Settings."
        case .network(let e):   return "Network error: \(e.localizedDescription)"
        case .api(let code, let body): return Self.formatAPIError(code: code, body: body)
        case .decoding(let e):  return "Decoding failed: \(e.localizedDescription)"
        case .speechDenied:     return "Speech recognition permission denied. Enable it in System Settings."
        case .microphoneDenied: return "Microphone permission denied. Enable it in System Settings."
        case .toolExecutionFailed(let n, let m): return "Tool \(n) execution failed: \(m)"
        case .cancelled:        return "Cancelled"
        case .invalidConfiguration(let r): return "Invalid configuration: \(r)"
        case .persistence(let e): return "Storage error: \(e.localizedDescription)"
        }
    }

    /// Extract human-readable message from provider API error body.
    /// Handles common shapes: OpenAI-style `{"error":{"message":"..."}}`,
    /// Anthropic `{"error":{"type":"...","message":"..."}}`, plain `{"error":"..."}`,
    /// plain string, or arbitrary text. Falls back to raw body.
    private static func formatAPIError(code: Int, body: String) -> String {
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        if let data = trimmed.data(using: .utf8),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let err = json["error"] as? [String: Any],
               let message = err["message"] as? String {
                return "API error \(code): \(message)"
            }
            if let err = json["error"] as? String {
                return "API error \(code): \(err)"
            }
            if let message = json["message"] as? String {
                return "API error \(code): \(message)"
            }
        }
        if trimmed.count < 200 {
            return "API error \(code): \(trimmed)"
        }
        return "API error \(code)"
    }
}

// MARK: - MessageChunk

/// LLM 流式响应分片
struct MessageChunk: Sendable {
    var delta: String                 // 本次增量文本
    var toolCalls: [ToolCall]?        // 本次增量工具调用
    var isFinal: Bool                 // 是否完成
    var finishReason: String?         // 完成原因（"stop" / "tool_calls" / "length"）

    static let initial = MessageChunk(delta: "", toolCalls: nil, isFinal: false, finishReason: nil)
}

// MARK: - ToolDefinition

/// 工具元信息（注册给 LLM）
struct ToolDefinition: Sendable, Hashable {
    let name: String
    let description: String
    let parameters: [String: String]   // 参数名 -> 类型描述
}
