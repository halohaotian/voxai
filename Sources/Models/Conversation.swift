// Conversation.swift — VoxAI Conversation Model (Agent A)
// Owned by agent-A. Do not modify outside Models/Persistence scope.

import Foundation
import SwiftData

// MARK: - Conversation

/// A complete chat conversation containing multiple messages.
@Model
final class Conversation {
    /// Unique identifier.
    @Attribute(.unique) var id: UUID

    /// Display title (defaults to first 30 chars of first user message).
    var title: String

    /// Creation timestamp.
    var createdAt: Date

    /// Last update timestamp (refreshed on each message append).
    var updatedAt: Date

    /// ID of the active APIProviderConfig for this conversation.
    var providerID: UUID?

    // MARK: Relationship

    /// Messages in this conversation, ordered by timestamp ascending.
    @Relationship(deleteRule: .cascade, inverse: \Message.conversation)
    var messages: [Message]

    // MARK: Init

    init(
        id: UUID = UUID(),
        title: String = "New Chat",
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        providerID: UUID? = nil,
        messages: [Message] = []
    ) {
        self.id = id
        self.title = title
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.providerID = providerID
        self.messages = messages
    }

    // MARK: Helpers

    /// Messages sorted by timestamp ascending.
    var sortedMessages: [Message] {
        messages.sorted { $0.timestamp < $1.timestamp }
    }

    /// Generate a title from the first user message content (max 30 chars).
    func updateTitleFromFirstMessage() {
        guard let firstUser = messages.first(where: { $0.role == .user }) else { return }
        let trimmed = firstUser.content.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            title = String(trimmed.prefix(30))
        }
    }
}
