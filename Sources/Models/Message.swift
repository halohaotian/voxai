// Message.swift — VoxAI Message Model (Agent A)
// Owned by agent-A. Do not modify outside Models/Persistence scope.

import Foundation
import SwiftData

// MARK: - MessageRole

/// Role of a message in the conversation.
enum MessageRole: String, Codable, Sendable, CaseIterable {
    case user
    case assistant
    case system
    case tool
}

// MARK: - MessageStatus

/// Lifecycle status of a message.
enum MessageStatus: String, Codable, Sendable, CaseIterable {
    case pending
    case streaming
    case complete
    case error
}

// MARK: - Message

/// A single chat message in a conversation.
@Model
final class Message {
    /// Unique identifier (immutable after creation).
    @Attribute(.unique) var id: UUID

    /// Raw value of MessageRole for SwiftData persistence.
    var roleRaw: String

    /// Message text content (appended during streaming).
    var content: String

    /// Message creation timestamp.
    var timestamp: Date

    /// Raw value of MessageStatus for SwiftData persistence.
    var statusRaw: String

    /// JSON-encoded array of ToolCalls associated with this message.
    var toolCallsData: Data?

    /// Name of the LLM provider that produced this message (e.g. "openai").
    var providerName: String?

    /// Error description when status == .error.
    var errorMessage: String?

    // MARK: Relationship

    /// Inverse relationship to parent Conversation.
    var conversation: Conversation?

    // MARK: Computed Properties

    var role: MessageRole {
        get { MessageRole(rawValue: roleRaw) ?? .user }
        set { roleRaw = newValue.rawValue }
    }

    var status: MessageStatus {
        get { MessageStatus(rawValue: statusRaw) ?? .pending }
        set { statusRaw = newValue.rawValue }
    }

    var toolCalls: [ToolCall]? {
        get {
            guard let data = toolCallsData else { return nil }
            return try? JSONDecoder().decode([ToolCall.Snapshot].self, from: data).map {
                ToolCall(id: $0.id, name: $0.name, arguments: $0.arguments, result: $0.result, status: $0.status)
            }
        }
        set {
            if let newValue {
                let snapshots = newValue.map { $0.snapshot }
                toolCallsData = try? JSONEncoder().encode(snapshots)
            } else {
                toolCallsData = nil
            }
        }
    }

    // MARK: Init

    init(
        id: UUID = UUID(),
        role: MessageRole,
        content: String,
        timestamp: Date = Date(),
        status: MessageStatus = .pending,
        toolCalls: [ToolCall]? = nil,
        providerName: String? = nil,
        errorMessage: String? = nil
    ) {
        self.id = id
        self.roleRaw = role.rawValue
        self.content = content
        self.timestamp = timestamp
        self.statusRaw = status.rawValue
        if let toolCalls {
            let snapshots = toolCalls.map { $0.snapshot }
            self.toolCallsData = try? JSONEncoder().encode(snapshots)
        } else {
            self.toolCallsData = nil
        }
        self.providerName = providerName
        self.errorMessage = errorMessage
    }
}
