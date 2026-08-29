// ConversationTests.swift — VoxAI Conversation Model Tests (Agent A)

import Testing
import Foundation
import SwiftData
@testable import VoxAI

@Suite("Conversation Model Tests")
struct ConversationTests {

    // MARK: - Init Tests

    @Test("Conversation init with defaults")
    func testConversationInit() {
        let conversation = Conversation()
        #expect(conversation.id != UUID())
        #expect(conversation.title == "New Chat")
        #expect(conversation.messages.isEmpty)
        #expect(conversation.providerID == nil)
    }

    @Test("Conversation init with provider")
    func testConversationInitWithProvider() {
        let providerID = UUID()
        let conversation = Conversation(
            title: "Test Chat",
            providerID: providerID
        )
        #expect(conversation.title == "Test Chat")
        #expect(conversation.providerID == providerID)
    }

    // MARK: - Message Sorting

    @Test("Conversation sortedMessages by timestamp")
    func testSortedMessages() async throws {
        let container = try ModelContainer(
            for: Conversation.self, Message.self, ToolCall.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)

        let conversation = Conversation()
        context.insert(conversation)

        let early = Message(role: .user, content: "first", timestamp: Date(timeIntervalSince1970: 1000))
        let late = Message(role: .assistant, content: "second", timestamp: Date(timeIntervalSince1970: 2000))
        let middle = Message(role: .user, content: "middle", timestamp: Date(timeIntervalSince1970: 1500))

        early.conversation = conversation
        late.conversation = conversation
        middle.conversation = conversation

        let sorted = conversation.sortedMessages
        #expect(sorted.count == 3)
        #expect(sorted[0].content == "first")
        #expect(sorted[1].content == "middle")
        #expect(sorted[2].content == "second")
    }

    // MARK: - Title Auto-generation

    @Test("Conversation title from first user message")
    func testTitleFromFirstMessage() {
        let conversation = Conversation()
        let userMsg = Message(role: .user, content: "What is the weather like today?")
        userMsg.conversation = conversation
        conversation.messages.append(userMsg)

        conversation.updateTitleFromFirstMessage()
        #expect(conversation.title == "What is the weather like today") // 30 chars
    }

    @Test("Conversation title truncation for long messages")
    func testTitleTruncation() {
        let conversation = Conversation()
        let longText = String(repeating: "A", count: 100)
        let userMsg = Message(role: .user, content: longText)
        userMsg.conversation = conversation
        conversation.messages.append(userMsg)

        conversation.updateTitleFromFirstMessage()
        #expect(conversation.title.count == 30)
    }

    @Test("Conversation title unchanged if no user message")
    func testTitleNoUserMessage() {
        let conversation = Conversation(title: "New Chat")
        let assistantMsg = Message(role: .assistant, content: "Hello")
        assistantMsg.conversation = conversation
        conversation.messages.append(assistantMsg)

        conversation.updateTitleFromFirstMessage()
        #expect(conversation.title == "New Chat")
    }

    // MARK: - UpdateAt

    @Test("Conversation updatedAt changes")
    func testUpdatedAt() {
        let initial = Date(timeIntervalSince1970: 1000)
        let conversation = Conversation(createdAt: initial, updatedAt: initial)

        let beforeUpdate = conversation.updatedAt
        conversation.updatedAt = Date()

        #expect(conversation.updatedAt > beforeUpdate)
    }
}
