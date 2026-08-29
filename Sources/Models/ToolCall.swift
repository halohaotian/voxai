// ToolCall.swift — VoxAI Tool Call Model (Agent A)
// Owned by agent-A. Do not modify outside Models/Persistence scope.
// Wave 3 集成修复：补充 import SwiftData

import Foundation
import SwiftData

// MARK: - ToolName

/// Names of locally executable tools.
enum ToolName: String, Codable, Sendable, CaseIterable {
    case calculator
    case datetime
    case deviceInfo
    case webSearch

    var displayName: String {
        switch self {
        case .calculator:  return "Calculator"
        case .datetime:    return "Date & Time"
        case .deviceInfo:  return "Device Info"
        case .webSearch:   return "Web Search"
        }
    }
}

// MARK: - ToolCallStatus

/// Status of a tool call execution.
enum ToolCallStatus: String, Codable, Sendable, CaseIterable {
    case pending
    case executing
    case success
    case failed
}

// MARK: - ToolCall

/// A tool call record embedded in Message.toolCalls.
/// Stored as JSON (Codable) inside Message — not a top-level @Model entity,
/// but VoxAIApp.swift registers ToolCall.self in the ModelContainer for
/// SwiftData schema awareness when queried independently.
@Model
final class ToolCall {
    /// Unique identifier (immutable after creation).
    @Attribute(.unique) var id: UUID

    /// Raw value of ToolName for SwiftData persistence.
    var nameRaw: String

    /// JSON-encoded arguments dictionary.
    var argumentsData: Data

    /// Execution result (nil until executed).
    var result: String?

    /// Raw value of ToolCallStatus.
    var statusRaw: String

    // MARK: Computed Properties

    var name: ToolName {
        get { ToolName(rawValue: nameRaw) ?? .calculator }
        set { nameRaw = newValue.rawValue }
    }

    var arguments: [String: String] {
        get {
            (try? JSONDecoder().decode([String: String].self, from: argumentsData)) ?? [:]
        }
        set {
            argumentsData = (try? JSONEncoder().encode(newValue)) ?? Data()
        }
    }

    var status: ToolCallStatus {
        get { ToolCallStatus(rawValue: statusRaw) ?? .pending }
        set { statusRaw = newValue.rawValue }
    }

    // MARK: Init

    init(
        id: UUID = UUID(),
        name: ToolName,
        arguments: [String: String] = [:],
        result: String? = nil,
        status: ToolCallStatus = .pending
    ) {
        self.id = id
        self.nameRaw = name.rawValue
        self.argumentsData = (try? JSONEncoder().encode(arguments)) ?? Data()
        self.result = result
        self.statusRaw = status.rawValue
    }
}

// MARK: - ToolCall + Convenience

extension ToolCall {
    /// Lightweight value-type snapshot for Codable / Sendable transfers.
    struct Snapshot: Identifiable, Hashable, Codable, Sendable {
        let id: UUID
        var name: ToolName
        var arguments: [String: String]
        var result: String?
        var status: ToolCallStatus
    }

    var snapshot: Snapshot {
        Snapshot(id: id, name: name, arguments: arguments, result: result, status: status)
    }
}
