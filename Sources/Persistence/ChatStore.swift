// ChatStore.swift — VoxAI Chat Persistence Store (Agent A)
// Owned by agent-A. Do not modify outside Models/Persistence scope.

import Foundation
import SwiftData

// MARK: - ChatStore

/// Main-actor isolated ObservableObject managing Conversation and Message persistence.
@MainActor
final class ChatStore: ObservableObject {

    @Published private(set) var conversations: [Conversation] = []

    private var modelContext: ModelContext!

    // MARK: Init

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        self.conversations = fetchAll()
    }

    /// Wave 3 集成修复：无参 init 支持 RootView @StateObject 模式
    /// 必须随后调用 configure(modelContext:) 注入 ModelContext
    init() {
        self.modelContext = nil
    }

    /// 延迟注入 ModelContext（无参 init 后调用）
    func configure(modelContext: ModelContext) {
        self.modelContext = modelContext
        self.conversations = fetchAll()
    }

    // MARK: - Conversation CRUD

    /// Create a new conversation and insert it at the top of the list.
    @discardableResult
    func createConversation(provider: APIProviderConfig?) -> Conversation {
        let conversation = Conversation(
            title: "New Chat",
            providerID: provider?.id
        )
        modelContext.insert(conversation)
        conversations.insert(conversation, at: 0)
        return conversation
    }

    /// Append a message to a conversation. Updates conversation.updatedAt.
    func append(_ message: Message, to conversationID: UUID) throws {
        guard let conversation = findConversation(by: conversationID) else {
            throw VoxAIError.persistence(NSError(domain: "ChatStore", code: 404, userInfo: [
                NSLocalizedDescriptionKey: "Conversation not found: \(conversationID)"
            ]))
        }

        message.conversation = conversation
        conversation.messages.append(message)
        conversation.updatedAt = Date()

        // Auto-generate title from first user message if still default
        if conversation.title == "New Chat" {
            conversation.updateTitleFromFirstMessage()
        }

        try save()
    }

    /// Update an existing message (used during streaming to update content/status).
    func update(_ message: Message) throws {
        guard message.conversation != nil else {
            throw VoxAIError.persistence(NSError(domain: "ChatStore", code: 404, userInfo: [
                NSLocalizedDescriptionKey: "Message has no associated conversation"
            ]))
        }
        message.conversation?.updatedAt = Date()
        try save()
    }

    /// Delete a conversation and all its messages (cascade).
    func delete(conversationID: UUID) throws {
        guard let conversation = findConversation(by: conversationID) else {
            throw VoxAIError.persistence(NSError(domain: "ChatStore", code: 404, userInfo: [
                NSLocalizedDescriptionKey: "Conversation not found: \(conversationID)"
            ]))
        }
        modelContext.delete(conversation)
        conversations.removeAll { $0.id == conversationID }
        try save()
    }

    /// Rename a conversation.
    func rename(conversationID: UUID, to title: String) throws {
        guard let conversation = findConversation(by: conversationID) else {
            throw VoxAIError.persistence(NSError(domain: "ChatStore", code: 404, userInfo: [
                NSLocalizedDescriptionKey: "Conversation not found: \(conversationID)"
            ]))
        }
        conversation.title = title
        try save()
    }

    // MARK: - Queries

    /// Fetch all conversations sorted by updatedAt descending.
    func fetchAll() -> [Conversation] {
        let descriptor = FetchDescriptor<Conversation>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    /// Get all messages for a conversation, sorted by timestamp ascending.
    func messages(for conversationID: UUID) -> [Message] {
        guard let conversation = findConversation(by: conversationID) else { return [] }
        return conversation.sortedMessages
    }

    // MARK: - Private Helpers

    private func findConversation(by id: UUID) -> Conversation? {
        let descriptor = FetchDescriptor<Conversation>(
            predicate: #Predicate { $0.id == id }
        )
        return try? modelContext.fetch(descriptor).first
    }

    @discardableResult
    private func save() throws {
        do {
            try modelContext.save()
            // Refresh published conversations list
            conversations = fetchAll()
            return
        } catch {
            throw VoxAIError.persistence(error)
        }
    }
}
