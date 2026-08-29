import XCTest
@testable import VoxAI

/// 测试 LLMService + MockLLMProvider 流式输出（不测网络）。
final class LLMServiceTests: XCTestCase {

    func testMockStreaming() async throws {
        let mockProvider = MockLLMProvider()
        let messages = [
            Message(role: .user, content: "你好，VoxAI！")
        ]

        let stream = mockProvider.stream(
            messages: messages,
            apiKey: "",
            model: "mock-echo",
            tools: nil
        )

        var chunks: [String] = []
        var sawFinal = false

        do {
            for try await chunk in stream {
                chunks.append(chunk.delta)
                if chunk.isFinal {
                    sawFinal = true
                }
            }
        } catch {
            // 模拟器上可能取消，不视为失败
            XCTFail("Mock stream 不应抛出错误：\(error)")
        }

        // 验证至少有内容返回
        XCTAssertFalse(chunks.isEmpty, "应至少返回一个 chunk")

        // Verify concatenated content contains user message echo
        let fullText = chunks.joined()
        XCTAssertTrue(fullText.contains("You said"), "should contain echo prefix")
        XCTAssertTrue(fullText.contains("你好，VoxAI"), "should contain user message content")

        // 验证有 final chunk
        XCTAssertTrue(sawFinal, "最后一个 chunk 应标记 isFinal")
    }

    func testMockValidateAlwaysTrue() async throws {
        let mockProvider = MockLLMProvider()
        let result = try await mockProvider.validate(apiKey: "anything", model: "mock")
        XCTAssertTrue(result, "Mock provider validate 应总返回 true")
    }

    func testMockStreamingMultipleMessages() async throws {
        let mockProvider = MockLLMProvider()
        let messages = [
            Message(role: .user, content: "第一个问题"),
            Message(role: .assistant, content: "回复"),
            Message(role: .user, content: "第二个问题")
        ]

        let stream = mockProvider.stream(
            messages: messages,
            apiKey: "",
            model: "mock-echo",
            tools: nil
        )

        var fullText = ""
        for try await chunk in stream {
            fullText += chunk.delta
        }

        // 应 echo 最后一条用户消息
        XCTAssertTrue(fullText.contains("第二个问题"), "应 echo 最后一条用户消息")
    }
}
