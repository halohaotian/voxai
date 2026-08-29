import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// 本地工具执行器（actor 保证线程安全）。
/// 实现 4 个工具：calculator / datetime / deviceInfo / webSearch。
actor ToolExecutor {

    /// 所有可用工具的元数据（注册给 LLM 的 function 定义）。
    static let availableTools: [ToolDefinition] = [
        ToolDefinition(
            name: "calculator",
            description: "Math calculation. Parses a math expression and returns the result.",
            parameters: ["expression": "string"]
        ),
        ToolDefinition(
            name: "datetime",
            description: "Get the current date and time.",
            parameters: ["timezone": "string"]
        ),
        ToolDefinition(
            name: "deviceInfo",
            description: "Get device information (model, OS version, etc.).",
            parameters: [:]
        ),
        ToolDefinition(
            name: "webSearch",
            description: "Web search (placeholder, not yet implemented).",
            parameters: ["query": "string"]
        )
    ]

    /// 执行工具调用。
    /// - Parameter call: ToolCall（含 name + arguments）
    /// - Returns: 工具执行结果字符串
    /// - Throws: VoxAIError.toolExecutionFailed
    func execute(_ call: ToolCall) async throws -> String {
        switch call.name {
        case .calculator:
            return try executeCalculator(arguments: call.arguments)
        case .datetime:
            return executeDateTime(arguments: call.arguments)
        case .deviceInfo:
            return executeDeviceInfo()
        case .webSearch:
            return executeWebSearch(arguments: call.arguments)
        }
    }

    // MARK: - Calculator

    /// 用 NSExpression 解析数学表达式。
    private func executeCalculator(arguments: [String: String]) throws -> String {
        let expression = arguments["expression"] ?? ""

        guard !expression.isEmpty else {
            throw VoxAIError.toolExecutionFailed(name: "calculator", message: "Missing 'expression' parameter")
        }

        // 安全过滤：仅允许数字、运算符和括号
        let allowed = CharacterSet(charactersIn: "0123456789+-*/().,% ")
        let trimmed = expression.filter { $0.unicodeScalars.allSatisfy { allowed.contains($0) } }

        guard !trimmed.isEmpty else {
            throw VoxAIError.toolExecutionFailed(name: "calculator", message: "Expression contains unsupported characters")
        }

        // 将 % 替换为 /100
        let sanitized = trimmed.replacingOccurrences(of: "%", with: "/100")

        do {
            let nsExpression = NSExpression(format: sanitized)
            let result = nsExpression.expressionValue(with: nil, context: nil)

            if let number = result as? NSNumber {
                let doubleValue = number.doubleValue
                // 整数结果去掉小数点
                if doubleValue == doubleValue.rounded() && abs(doubleValue) < 1e15 {
                    return String(Int64(doubleValue))
                }
                return String(doubleValue)
            } else {
                throw VoxAIError.toolExecutionFailed(name: "calculator", message: "Unable to evaluate expression")
            }
        } catch let error as VoxAIError {
            throw error
        } catch {
            throw VoxAIError.toolExecutionFailed(name: "calculator", message: "Invalid expression: \(error.localizedDescription)")
        }
    }

    // MARK: - DateTime

    /// 返回当前日期时间，支持可选 timezone 参数。
    private func executeDateTime(arguments: [String: String]) -> String {
        let now = Date()

        var timeZone = TimeZone.current
        if let tzIdentifier = arguments["timezone"], let tz = TimeZone(identifier: tzIdentifier) {
            timeZone = tz
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en-US")
        formatter.timeZone = timeZone
        formatter.dateFormat = "EEEE, MMM d, yyyy · h:mm a"

        return formatter.string(from: now)
    }

    // MARK: - Device Info

    /// 返回设备信息。
    private func executeDeviceInfo() -> String {
        #if canImport(UIKit)
        let device = UIDevice.current
        return "Model: \(device.model)\nOS: \(device.systemName) \(device.systemVersion)\nName: \(device.name)"
        #else
        return "Device info unavailable (non-iOS platform)"
        #endif
    }

    // MARK: - Web Search (Stub)

    /// Phase 4 占位实现 — 不实际联网。
    private func executeWebSearch(arguments: [String: String]) -> String {
        let query = arguments["query"] ?? "(empty)"
        return "[Web search for \"\(query)\" requires an API key — currently a placeholder response.]"
    }
}
