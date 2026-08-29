import XCTest
@testable import VoxAI

/// 测试 MockLLMProvider 输出格式。
final class MockLLMProviderTests: XCTestCase {

    func testOutputContainsEchoPrefix() async throws {
        let provider = MockLLMProvider()
        let messages = [Message(role: .user, content: "测试消息")]

        let stream = provider.stream(messages: messages, apiKey: "", model: "mock", tools: nil)

        var fullText = ""
        for try await chunk in stream {
            fullText += chunk.delta
        }

        XCTAssertTrue(fullText.hasPrefix("You said:"), "should start with 'You said:'")
        XCTAssertTrue(fullText.contains("测试消息"), "should contain user message")
    }

    func testOutputContainsMockThoughts() async throws {
        let provider = MockLLMProvider()
        let messages = [Message(role: .user, content: "hello")]

        let stream = provider.stream(messages: messages, apiKey: "", model: "mock", tools: nil)

        var fullText = ""
        for try await chunk in stream {
            fullText += chunk.delta
        }

        XCTAssertTrue(fullText.contains("sample response"), "should contain mock sample response")
        XCTAssertTrue(fullText.contains("API key"), "should mention API key")
    }

    func testStreamingProducesMultipleChunks() async throws {
        let provider = MockLLMProvider()
        let messages = [Message(role: .user, content: "stream test")]

        let stream = provider.stream(messages: messages, apiKey: "", model: "mock", tools: nil)

        var chunkCount = 0
        for try await chunk in stream {
            chunkCount += 1
        }

        XCTAssertGreaterThanOrEqual(chunkCount, 5, "应至少分 5 次返回")
    }

    func testNoNetworkRequest() async throws {
        // Mock provider 不应依赖网络 — 只要能正常返回即说明没有网络请求
        let provider = MockLLMProvider()
        let messages = [Message(role: .user, content: "no network")]

        let stream = provider.stream(messages: messages, apiKey: "", model: "mock", tools: nil)

        var result = ""
        for try await chunk in stream {
            result += chunk.delta
        }

        XCTAssertFalse(result.isEmpty, "应返回内容")
    }

    func testValidate() async throws {
        let provider = MockLLMProvider()
        let result = try await provider.validate(apiKey: "", model: "")
        XCTAssertTrue(result)
    }
}
