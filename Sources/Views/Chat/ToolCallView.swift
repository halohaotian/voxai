// ToolCallView.swift — VoxAI 工具调用可视化卡片（Signature Moment #4）
// 半透明 glassBackground，展示工具名称 + 参数 + 状态 + 结果

import SwiftUI

struct ToolCallView: View {
    let toolCall: ToolCall

    private var displayName: String {
        switch toolCall.name {
        case .calculator:  return "Calculator"
        case .datetime:    return "Date & Time"
        case .deviceInfo:  return "Device Info"
        case .webSearch:   return "Web Search"
        }
    }

    private var iconName: String {
        switch toolCall.name {
        case .calculator:  return "plus.forwardslash.minus"
        case .datetime:    return "clock.fill"
        case .deviceInfo:  return "iphone"
        case .webSearch:   return "magnifyingglass"
        }
    }

    private var statusColor: Color {
        switch toolCall.status {
        case .pending:    return .auroraAmber
        case .executing:  return .auroraCyan
        case .success:    return .auroraTeal
        case .failed:     return .auroraPink
        }
    }

    private var statusIcon: String {
        switch toolCall.status {
        case .pending:    return "hourglass"
        case .executing:  return "arrow.trianglehead.clockwise.rotate.90"
        case .success:    return "checkmark.circle.fill"
        case .failed:     return "xmark.circle.fill"
        }
    }

    var body: some View {
        HStack(spacing: Metrics.paddingS) {
            Image(systemName: iconName)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.auroraMain)
                .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: Metrics.paddingXS) {
                Text(displayName)
                    .font(.voxBodySmall.weight(.semibold))
                    .foregroundStyle(Color.voxTextPrimary)

                // 参数
                if !toolCall.arguments.isEmpty {
                    Text(argumentsDescription)
                        .font(.voxMono)
                        .foregroundStyle(Color.voxTextSecondary)
                        .lineLimit(2)
                }

                // 结果
                if let result = toolCall.result {
                    Text(result)
                        .font(.voxBodySmall)
                        .foregroundStyle(statusColor)
                        .lineLimit(3)
                }
            }

            Spacer()

            Image(systemName: statusIcon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(statusColor)
        }
        .padding(Metrics.paddingS + Metrics.paddingXS)
        .glassBackground(cornerRadius: Metrics.chipRadius, tint: .auroraPurple)
        .transition(.asymmetric(
            insertion: .scale(scale: 0.8).combined(with: .opacity).animation(.voxBouncy),
            removal: .opacity.combined(with: .scale(scale: 0.9)).animation(.voxSnappy)
        ))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Tool call \(displayName)")
    }

    private var argumentsDescription: String {
        toolCall.arguments
            .sorted(by: { $0.key < $1.key })
            .map { "\($0.key): \($0.value)" }
            .joined(separator: ", ")
    }
}

#if DEBUG
// Preview depends on ToolCall model from Agent A.
// Uncomment after Agent A completes ToolCall implementation:
// #Preview {
//     ToolCallView(
//         toolCall: ToolCall(
//             id: UUID(),
//             name: .datetime,
//             arguments: ["timezone": "Asia/Shanghai"],
//             result: "2024年6月23日 14:30 CST",
//             status: .success
//         )
//     )
//     .padding()
//     .background(Color.auroraDeep)
// }
#endif
