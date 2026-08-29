// MessageTests.swift — VoxAI Message Model Tests (Agent A)

import Testing
import Foundation
import SwiftData
@testable import VoxAI

@Suite("Message Model Tests")
struct MessageTests {

    // MARK: - Init Tests

    @Test("Message init with defaults")
    func testMessageInit() {
        let message = Message(role: .user, content: "Hello")
        #expect(message.id != UUID(uuidString: UUID_NULL))
        #expect(message.role == .user)
        #expect(message.content == "Hello")
        #expect(message.status == .pending)
        #expect(message.toolCalls == nil)
        #expect(message.providerName == nil)
        #expect(message.errorMessage == nil)
    }

    @Test("Message init with all parameters")
    func testMessageInitFull() {
        let id = UUID()
        let timestamp = Date()
        let message = Message(
            id: id,
            role: .assistant,
            content: "Hi there",
            timestamp: timestamp,
            status: .complete,
            providerName: "openai"
        )
        #expect(message.id == id)
        #expect(message.role == .assistant)
        #expect(message.content == "Hi there")
        #expect(message.timestamp == timestamp)
        #expect(message.status == .complete)
        #expect(message.providerName == "openai")
    }

    // MARK: - Role Tests

    @Test("MessageRole all cases")
    func testMessageRoleCases() {
        #expect(MessageRole.allCases.count == 4)
        #expect(MessageRole(rawValue: "user") == .user)
        #expect(MessageRole(rawValue: "assistant") == .assistant)
        #expect(MessageRole(rawValue: "system") == .system)
        #expect(MessageRole(rawValue: "tool") == .tool)
        #expect(MessageRole(rawValue: "invalid") == nil)
    }

    @Test("Message role getter/setter")
    func testRoleSetter() {
        let message = Message(role: .user, content: "test")
        message.role = .assistant
        #expect(message.roleRaw == "assistant")
        #expect(message.role == .assistant)
    }

    // MARK: - Status Tests

    @Test("MessageStatus all cases")
    func testMessageStatusCases() {
        #expect(MessageStatus.allCases.count == 4)
        #expect(MessageStatus(rawValue: "pending") == .pending)
        #expect(MessageStatus(rawValue: "streaming") == .streaming)
        #expect(MessageStatus(rawValue: "complete") == .complete)
        #expect(MessageStatus(rawValue: "error") == .error)
    }

    @Test("Message status transitions")
    func testStatusTransitions() {
        let message = Message(role: .assistant, content: "")
        #expect(message.status == .pending)

        message.status = .streaming
        #expect(message.statusRaw == "streaming")

        message.status = .complete
        #expect(message.statusRaw == "complete")

        message.status = .error
        message.errorMessage = "Network timeout"
        #expect(message.status == .error)
        #expect(message.errorMessage == "Network timeout")
    }

    // MARK: - ToolCalls Tests

    @Test("Message toolCalls encode/decode")
    func testToolCallsRoundTrip() {
        let toolCall = ToolCall(name: .calculator, arguments: ["expression": "2+2"], result: "4", status: .success)
        let message = Message(role: .assistant, content: "Let me calculate", toolCalls: [toolCall])

        let decoded = message.toolCalls
        #expect(decoded != nil)
        #expect(decoded?.count == 1)
        #expect(decoded?[0].name == .calculator)
        #expect(decoded?[0].arguments["expression"] == "2+2")
        #expect(decoded?[0].result == "4")
        #expect(decoded?[0].status == .success)
    }

    @Test("Message toolCalls nil when not set")
    func testToolCallsNil() {
        let message = Message(role: .user, content: "Hi")
        #expect(message.toolCalls == nil)
    }

    // MARK: - Id Immutability

    @Test("Message id is stable after creation")
    func testIdStability() {
        let message = Message(role: .user, content: "test")
        let originalId = message.id
        message.content = "updated content"
        message.status = .complete
        #expect(message.id == originalId)
    }
}

private let UUID_NULL = "00000000-0000-0000-0000-000000000000"
