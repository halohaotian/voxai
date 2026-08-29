// ToolCallTests.swift — VoxAI ToolCall Model Tests (Agent A)

import Testing
import Foundation
@testable import VoxAI

@Suite("ToolCall Model Tests")
struct ToolCallTests {

    // MARK: - ToolName Enum

    @Test("ToolName all cases")
    func testToolNameCases() {
        #expect(ToolName.allCases.count == 4)
        #expect(ToolName.allCases.contains(.calculator))
        #expect(ToolName.allCases.contains(.datetime))
        #expect(ToolName.allCases.contains(.deviceInfo))
        #expect(ToolName.allCases.contains(.webSearch))
    }

    @Test("ToolName raw values")
    func testToolNameRawValues() {
        #expect(ToolName.calculator.rawValue == "calculator")
        #expect(ToolName.datetime.rawValue == "datetime")
        #expect(ToolName.deviceInfo.rawValue == "deviceInfo")
        #expect(ToolName.webSearch.rawValue == "webSearch")
    }

    @Test("ToolName display names")
    func testToolNameDisplayNames() {
        #expect(ToolName.calculator.displayName == "Calculator")
        #expect(ToolName.datetime.displayName == "Date & Time")
        #expect(ToolName.deviceInfo.displayName == "Device Info")
        #expect(ToolName.webSearch.displayName == "Web Search")
    }

    // MARK: - ToolCallStatus Enum

    @Test("ToolCallStatus all cases")
    func testStatusCases() {
        #expect(ToolCallStatus.allCases.count == 4)
        #expect(ToolCallStatus.allCases.contains(.pending))
        #expect(ToolCallStatus.allCases.contains(.executing))
        #expect(ToolCallStatus.allCases.contains(.success))
        #expect(ToolCallStatus.allCases.contains(.failed))
    }

    @Test("ToolCallStatus raw values")
    func testStatusRawValues() {
        #expect(ToolCallStatus.pending.rawValue == "pending")
        #expect(ToolCallStatus.executing.rawValue == "executing")
        #expect(ToolCallStatus.success.rawValue == "success")
        #expect(ToolCallStatus.failed.rawValue == "failed")
    }

    // MARK: - ToolCall Init

    @Test("ToolCall init with defaults")
    func testToolCallInitDefaults() {
        let call = ToolCall(name: .calculator)
        #expect(call.id != UUID())
        #expect(call.name == .calculator)
        #expect(call.arguments.isEmpty)
        #expect(call.result == nil)
        #expect(call.status == .pending)
    }

    @Test("ToolCall init with all parameters")
    func testToolCallInitFull() {
        let id = UUID()
        let call = ToolCall(
            id: id,
            name: .datetime,
            arguments: ["timezone": "Asia/Shanghai"],
            result: "2024-01-01 12:00:00 CST",
            status: .success
        )
        #expect(call.id == id)
        #expect(call.name == .datetime)
        #expect(call.arguments["timezone"] == "Asia/Shanghai")
        #expect(call.result == "2024-01-01 12:00:00 CST")
        #expect(call.status == .success)
    }

    // MARK: - Computed Property Setters

    @Test("ToolCall status transitions")
    func testStatusTransitions() {
        let call = ToolCall(name: .calculator)
        call.status = .executing
        #expect(call.statusRaw == "executing")
        call.status = .success
        call.result = "42"
        #expect(call.statusRaw == "success")
        #expect(call.result == "42")
    }

    @Test("ToolCall name setter")
    func testNameSetter() {
        let call = ToolCall(name: .calculator)
        call.name = .webSearch
        #expect(call.nameRaw == "webSearch")
        #expect(call.name == .webSearch)
    }

    @Test("ToolCall arguments setter")
    func testArgumentsSetter() {
        let call = ToolCall(name: .calculator)
        call.arguments = ["expression": "1 + 2", "precision": "2"]
        #expect(call.arguments["expression"] == "1 + 2")
        #expect(call.arguments["precision"] == "2")
    }

    // MARK: - Snapshot

    @Test("ToolCall snapshot")
    func testSnapshot() {
        let call = ToolCall(
            name: .deviceInfo,
            arguments: ["detail": "model"],
            result: "iPhone 15 Pro",
            status: .success
        )
        let snapshot = call.snapshot
        #expect(snapshot.id == call.id)
        #expect(snapshot.name == .deviceInfo)
        #expect(snapshot.arguments["detail"] == "model")
        #expect(snapshot.result == "iPhone 15 Pro")
        #expect(snapshot.status == .success)
    }
}
