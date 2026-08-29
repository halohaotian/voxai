// ChatStoreTests.swift — VoxAI ChatStore Persistence Tests (Agent A)

import Testing
import Foundation
import SwiftData
@testable import VoxAI

@MainActor
@Suite("ChatStore Tests")
struct ChatStoreTests {

    // MARK: - Helpers

    private func makeStore() throws -> (ChatStore, ModelContext) {
        let container = try ModelContainer(
            for: Conversation.self, Message.self, APIProviderConfig.self, AppSettings.self, ToolCall.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        let store = ChatStore(modelContext: context)
        return (store, context)
    }

    // MARK: - Create Conversation

    @Test("Create conversation adds to list")
    func testCreateConversation() throws {
        let (store, _) = try makeStore()
        #expect(store.conversations.isEmpty)

        let conversation = store.createConversation(provider: nil)
        #expect(store.conversations.count == 1)
        #expect(store.conversations.first?.id == conversation.id)
        #expect(conversation.title == "New Chat")
    }

    @Test("Create conversation with provider")
    func testCreateWithProvider() throws {
        let container = try ModelContainer(
            for: Conversation.self, Message.self, APIProviderConfig.self, AppSettings.self, ToolCall.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        let provider = APIProviderConfig(provider: .openai, displayName: "Test", apiKeyRef: "ref")
        context.insert(provider)
        try context.save()

        let store = ChatStore(modelContext: context)
        let conversation = store.createConversation(provider: provider)
        #expect(conversation.providerID == provider.id)
    }

    // MARK: - Append Message

    @Test("Append message to conversation")
    func testAppendMessage() throws {
        let (store, _) = try makeStore()
        let conversation = store.createConversation(provider: nil)

        let userMsg = Message(role: .user, content: "Hello")
        try store.append(userMsg, to: conversation.id)

        let messages = store.messages(for: conversation.id)
        #expect(messages.count == 1)
        #expect(messages.first?.content == "Hello")
    }

    @Test("Append message updates conversation title")
    func testAppendUpdatesTitle() throws {
        let (store, _) = try makeStore()
        let conversation = store.createConversation(provider: nil)

        let userMsg = Message(role: .user, content: "What is the weather?")
        try store.append(userMsg, to: conversation.id)

        // Title should be auto-generated from first user message
        let updated = store.conversations.first { $0.id == conversation.id }
        #expect(updated?.title == "What is the weather?")
    }

    @Test("Append multiple messages preserves order")
    func testAppendMultipleMessages() throws {
        let (store, _) = try makeStore()
        let conversation = store.createConversation(provider: nil)

        let msg1 = Message(role: .user, content: "First", timestamp: Date(timeIntervalSince1970: 1000))
        let msg2 = Message(role: .assistant, content: "Second", timestamp: Date(timeIntervalSince1970: 2000))
        let msg3 = Message(role: .user, content: "Third", timestamp: Date(timeIntervalSince1970: 3000))

        try store.append(msg1, to: conversation.id)
        try store.append(msg2, to: conversation.id)
        try store.append(msg3, to: conversation.id)

        let messages = store.messages(for: conversation.id)
        #expect(messages.count == 3)
        #expect(messages[0].content == "First")
        #expect(messages[1].content == "Second")
        #expect(messages[2].content == "Third")
    }

    // MARK: - Update Message

    @Test("Update message during streaming")
    func testUpdateMessage() throws {
        let (store, _) = try makeStore()
        let conversation = store.createConversation(provider: nil)

        let assistantMsg = Message(role: .assistant, content: "", status: .streaming)
        try store.append(assistantMsg, to: conversation.id)

        assistantMsg.content = "Hello world"
        assistantMsg.status = .complete
        try store.update(assistantMsg)

        let messages = store.messages(for: conversation.id)
        #expect(messages.first?.content == "Hello world")
        #expect(messages.first?.status == .complete)
    }

    // MARK: - Delete Conversation

    @Test("Delete conversation")
    func testDeleteConversation() throws {
        let (store, _) = try makeStore()
        let conversation = store.createConversation(provider: nil)

        let msg = Message(role: .user, content: "Test")
        try store.append(msg, to: conversation.id)

        try store.delete(conversationID: conversation.id)

        #expect(store.conversations.isEmpty)
        #expect(store.messages(for: conversation.id).isEmpty)
    }

    // MARK: - Rename

    @Test("Rename conversation")
    func testRename() throws {
        let (store, _) = try makeStore()
        let conversation = store.createConversation(provider: nil)

        try store.rename(conversationID: conversation.id, to: "My Custom Title")

        let updated = store.conversations.first { $0.id == conversation.id }
        #expect(updated?.title == "My Custom Title")
    }

    // MARK: - Fetch All

    @Test("Fetch all sorted by updatedAt descending")
    func testFetchAllSorted() throws {
        let (store, _) = try makeStore()

        let conv1 = store.createConversation(provider: nil)
        // Small delay to ensure different timestamps
        let conv2 = store.createConversation(provider: nil)

        // conv2 was created later, should be first
        #expect(store.conversations.first?.id == conv2.id)

        // Append a message to conv1 to update its updatedAt
        let msg = Message(role: .user, content: "Hi")
        try store.append(msg, to: conv1.id)

        // Now conv1 should be first (most recently updated)
        #expect(store.conversations.first?.id == conv1.id)
    }

    // MARK: - Full Conversation Flow

    @Test("Full conversation flow: create -> append -> update -> complete -> delete")
    func testFullFlow() throws {
        let (store, _) = try makeStore()

        // 1. Create
        let conversation = store.createConversation(provider: nil)
        #expect(store.conversations.count == 1)

        // 2. Append user message
        let userMsg = Message(role: .user, content: "Calculate 2+2")
        try store.append(userMsg, to: conversation.id)

        // 3. Append assistant streaming message
        let assistantMsg = Message(role: .assistant, content: "", status: .streaming)
        try store.append(assistantMsg, to: conversation.id)

        // 4. Update with streamed content
        assistantMsg.content = "The answer is 4."
        assistantMsg.status = .complete
        try store.update(assistantMsg)

        // Verify
        let messages = store.messages(for: conversation.id)
        #expect(messages.count == 2)
        #expect(messages[0].role == .user)
        #expect(messages[1].role == .assistant)
        #expect(messages[1].content == "The answer is 4.")
        #expect(messages[1].status == .complete)

        // 5. Delete
        try store.delete(conversationID: conversation.id)
        #expect(store.conversations.isEmpty)
    }
}
