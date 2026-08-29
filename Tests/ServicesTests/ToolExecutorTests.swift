import XCTest
@testable import VoxAI

/// 测试 ToolExecutor — calculator / datetime / deviceInfo / webSearch。
final class ToolExecutorTests: XCTestCase {

    let executor = ToolExecutor()

    // MARK: - Calculator

    func testCalculatorSimpleAddition() async throws {
        let call = ToolCall(name: .calculator, arguments: ["expression": "1+2+3"])
        let result = try await executor.execute(call)
        XCTAssertEqual(result, "6", "1+2+3 应等于 6")
    }

    func testCalculatorMultiplication() async throws {
        let call = ToolCall(name: .calculator, arguments: ["expression": "7*8"])
        let result = try await executor.execute(call)
        XCTAssertEqual(result, "56", "7*8 应等于 56")
    }

    func testCalculatorComplexExpression() async throws {
        let call = ToolCall(name: .calculator, arguments: ["expression": "(10+5)*2"])
        let result = try await executor.execute(call)
        XCTAssertEqual(result, "30", "(10+5)*2 应等于 30")
    }

    func testCalculatorDivision() async throws {
        let call = ToolCall(name: .calculator, arguments: ["expression": "100/4"])
        let result = try await executor.execute(call)
        XCTAssertEqual(result, "25", "100/4 应等于 25")
    }

    func testCalculatorPercentage() async throws {
        let call = ToolCall(name: .calculator, arguments: ["expression": "200*10%"])
        let result = try await executor.execute(call)
        XCTAssertEqual(result, "20", "200*10% 应等于 20")
    }

    func testCalculatorEmptyExpressionThrows() async throws {
        let call = ToolCall(name: .calculator, arguments: ["expression": ""])
        do {
            _ = try await executor.execute(call)
            XCTFail("空表达式应抛出错误")
        } catch let error as VoxAIError {
            if case .toolExecutionFailed(let name, _) = error {
                XCTAssertEqual(name, "calculator")
            } else {
                XCTFail("应为 toolExecutionFailed 错误")
            }
        }
    }

    // MARK: - DateTime

    func testDateTimeReturnsNonEmpty() async throws {
        let call = ToolCall(name: .datetime, arguments: [:])
        let result = try await executor.execute(call)
        XCTAssertFalse(result.isEmpty, "datetime should return non-empty string")
        // English date format: "EEEE, MMM d, yyyy · h:mm a" — check for AM/PM marker
        XCTAssertTrue(result.contains("AM") || result.contains("PM"), "should contain English date format with AM/PM")
    }

    func testDateTimeWithTimezone() async throws {
        let call = ToolCall(name: .datetime, arguments: ["timezone": "Asia/Shanghai"])
        let result = try await executor.execute(call)
        XCTAssertFalse(result.isEmpty, "指定时区也应返回非空结果")
    }

    // MARK: - Device Info

    func testDeviceInfoContainsModel() async throws {
        let call = ToolCall(name: .deviceInfo, arguments: [:])
        let result = try await executor.execute(call)
        // 在模拟器上运行，应包含 iPhone 或 iPad
        let lower = result.lowercased()
        XCTAssertTrue(
            lower.contains("iphone") || lower.contains("ipad") || result.contains("设备型号"),
            "deviceInfo 应包含设备型号信息"
        )
    }

    // MARK: - Web Search

    func testWebSearchReturnsStub() async throws {
        let call = ToolCall(name: .webSearch, arguments: ["query": "test query"])
        let result = try await executor.execute(call)
        XCTAssertTrue(result.contains("网络搜索") || result.contains("API key"), "webSearch 应返回 stub 提示")
        XCTAssertTrue(result.contains("test query"), "应包含查询内容")
    }

    // MARK: - Available Tools

    func testAvailableToolsCount() {
        let tools = ToolExecutor.availableTools
        XCTAssertEqual(tools.count, 4, "应有 4 个工具定义")
    }

    func testAvailableToolsNames() {
        let tools = ToolExecutor.availableTools
        let names = tools.map { $0.name }.sorted()
        XCTAssertEqual(names, ["calculator", "datetime", "deviceInfo", "webSearch"].sorted())
    }
}
