import Foundation

/// Mock LLM Provider — 不发起任何网络请求。
/// 用于 Phase 4 模拟器测试和首次启动 demo。
/// 行为：固定 200ms 延迟 → 流式返回 "你刚才说：\(用户消息)。" + 模拟思考回复，分 5-10 次 yield。
final class MockLLMProvider: LLMProviding, @unchecked Sendable {

    /// 模拟思考回复模板
    private static let mockThoughts = """
    This is a sample response. Once you add an OpenAI / Anthropic / DeepSeek / GLM API key in Settings, I will actually think about your question.

    You can:
    • Go to Settings to configure an AI provider
    • Choose different models (e.g. GPT-4o, Claude, DeepSeek, GLM-4.5)
    • Enable voice input and voice playback
    • Use tools like Calculator, Date & Time, and more

    VoxAI makes AI conversations more natural.
    """

    func stream(messages: [Message], apiKey: String, model: String, tools: [ToolDefinition]?) -> AsyncThrowingStream<MessageChunk, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                // 1. 固定 200ms 延迟
                try? await Task.sleep(nanoseconds: 200_000_000)

                if Task.isCancelled {
                    continuation.finish(throwing: VoxAIError.cancelled)
                    return
                }

                // 2. 取用户最后一条消息
                let lastUserMessage = messages.last(where: { $0.role == .user })?.content ?? "(empty)"

                // 3. 构建完整响应
                let fullResponse = "You said: \(lastUserMessage)\n\n\(Self.mockThoughts)"

                // 4. 分 5-10 次返回（按字符数均匀切分）
                let chunkCount = 8
                let chars = Array(fullResponse)
                let chunkSize = max(1, chars.count / chunkCount)

                var chunks: [String] = []
                var index = 0
                while index < chars.count {
                    let endIndex = min(index + chunkSize, chars.count)
                    chunks.append(String(chars[index..<endIndex]))
                    index = endIndex
                }

                // 5. 流式 yield，每 30-50ms 一个 chunk
                for (i, chunk) in chunks.enumerated() {
                    if Task.isCancelled {
                        continuation.finish(throwing: VoxAIError.cancelled)
                        return
                    }

                    let delayNanos = UInt64.random(in: 30_000_000...50_000_000)
                    try? await Task.sleep(nanoseconds: delayNanos)

                    let isFinal = (i == chunks.count - 1)
                    continuation.yield(MessageChunk(
                        delta: chunk,
                        toolCalls: nil,
                        isFinal: isFinal,
                        finishReason: isFinal ? "stop" : nil
                    ))
                }

                continuation.finish()
            }

            continuation.onTermination = { @Sendable _ in
                task.cancel()
            }
        }
    }

    func validate(apiKey: String, model: String) async throws -> Bool {
        // Mock provider 总是有效
        true
    }
}
