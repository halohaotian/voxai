// MessageBubbleView.swift — VoxAI 消息气泡
// 用户气泡（右对齐，auroraTeal→Cyan 渐变，底部右圆角4）
// AI 气泡（左对齐，glassBackground + auroraMid 底，底部左圆角4 + AssistantAvatar）
// 支持 streaming/error/pending 状态 + TTS 朗读呼吸效果

import SwiftUI

/// AI 气泡的玻璃+极光背景（提取复用）
private struct AssistantBubbleBackground: ViewModifier {
    private let shape = UnevenRoundedRectangle(
        topLeadingRadius: Metrics.bubbleRadius,
        bottomLeadingRadius: 4,
        bottomTrailingRadius: Metrics.bubbleRadius,
        topTrailingRadius: Metrics.bubbleRadius
    )

    func body(content: Content) -> some View {
        content
            .background(shape.fill(.ultraThinMaterial))
            .background(shape.fill(Color.auroraMid.opacity(0.6)))
            .overlay(shape.stroke(Color.glassStroke, lineWidth: 0.5))
            .overlay(shape.fill(Color.auroraPurple.opacity(0.08)))
            .shadow(color: Color.auroraPurple.opacity(0.4), radius: 12, y: 4)
    }
}

struct MessageBubbleView: View {
    let message: Message
    var isBeingSpoken: Bool = false
    var onRetry: (() -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var speakingPulse = false

    private var isUser: Bool { message.role == .user }

    var body: some View {
        HStack(alignment: .top, spacing: Metrics.paddingS) {
            if isUser {
                Spacer(minLength: 0)
                userBubble
            } else {
                assistantAvatar
                assistantBubble
                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, Metrics.padding)
        .padding(.vertical, Metrics.paddingXS)
        .onChange(of: isBeingSpoken) { _, newValue in
            if newValue && !reduceMotion {
                speakingPulse = true
            } else {
                speakingPulse = false
            }
        }
    }

    // MARK: - User Bubble

    private var userBubble: some View {
        VStack(alignment: .trailing, spacing: Metrics.paddingXS) {
            Text(message.content)
                .font(.voxBodyLarge)
                .foregroundStyle(.voxTextPrimary)
                .lineSpacing(3)
                .frame(maxWidth: UIScreen.main.bounds.width * Metrics.userBubbleMaxWidthRatio, alignment: .trailing)
                .padding(.horizontal, Metrics.padding - Metrics.paddingXS)
                .padding(.vertical, Metrics.paddingS + 2)

            if message.status == .error, let err = message.errorMessage {
                HStack(spacing: Metrics.paddingXS) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 12))
                    Text(err)
                        .font(.voxBodySmall)
                }
                .foregroundStyle(.auroraPink)
            }
        }
        .background(
            LinearGradient.messageUser,
            in: UnevenRoundedRectangle(
                topLeadingRadius: Metrics.bubbleRadius,
                bottomLeadingRadius: Metrics.bubbleRadius,
                bottomTrailingRadius: 4,
                topTrailingRadius: Metrics.bubbleRadius
            )
        )
        .scaleEffect(speakingPulse ? 1.02 : 1.0)
        .animation(reduceMotion ? nil : .voxBouncy.repeatForever(autoreverses: true), value: speakingPulse)
        .transition(.asymmetric(
            insertion: .scale(scale: 0.85).combined(with: .opacity).animation(.voxBouncy),
            removal: .opacity.animation(.voxSnappy)
        ))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("You said: \(message.content)")
    }

    // MARK: - Assistant

    private var assistantAvatar: some View {
        AssistantAvatar(isThinking: message.status == .pending || message.status == .streaming)
            .padding(.top, 2)
    }

    private var assistantBubble: some View {
        VStack(alignment: .leading, spacing: Metrics.paddingS) {
            // 流式/等待中
            if message.status == .pending || (message.status == .streaming && message.content.isEmpty) {
                ThinkingIndicator()
            }

            // 内容
            if !message.content.isEmpty {
                Text(message.content)
                    .font(.voxBodyLarge)
                    .foregroundStyle(.voxTextPrimary)
                    .lineSpacing(3)
                    .frame(maxWidth: UIScreen.main.bounds.width * Metrics.assistantBubbleMaxWidthRatio - Metrics.assistantAvatarSize, alignment: .leading)
                    .textSelection(.enabled)
            }

            // 工具调用
            if let toolCalls = message.toolCalls {
                ForEach(toolCalls) { tc in
                    ToolCallView(toolCall: tc)
                }
            }

            // 错误 + 重试
            if message.status == .error {
                HStack(spacing: Metrics.paddingS) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.auroraPink)
                    Text(message.errorMessage ?? "Unknown error")
                        .font(.voxBodySmall)
                        .foregroundStyle(.auroraPink)
                    if let onRetry {
                        Spacer()
                        Button {
                            Haptics.tap()
                            onRetry()
                        } label: {
                            Text("Retry")
                                .font(.voxBodySmall.weight(.semibold))
                                .foregroundStyle(.auroraCyan)
                        }
                        .sensoryFeedback(.impact(weight: .light), trigger: message.id)
                    }
                }
            }
        }
        .padding(.horizontal, Metrics.padding - 2)
        .padding(.vertical, Metrics.paddingS + 2)
        .modifier(AssistantBubbleBackground())
        .scaleEffect(speakingPulse ? 1.02 : 1.0)
        .animation(reduceMotion ? nil : .voxBouncy.repeatForever(autoreverses: true), value: speakingPulse)
        .transition(.asymmetric(
            insertion: .scale(scale: 0.85).combined(with: .opacity).animation(.voxBouncy),
            removal: .opacity.animation(.voxSnappy)
        ))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("AI response: \(message.content.isEmpty ? "Thinking..." : message.content)")
    }
}

#if DEBUG
// Preview depends on Message model from Agent A.
// Uncomment after Agent A completes:
// #Preview {
//     VStack {
//         MessageBubbleView(
//             message: Message(
//                 id: UUID(),
//                 role: .user,
//                 content: "你好，请介绍一下你自己",
//                 timestamp: Date(),
//                 status: .complete
//             )
//         )
//         MessageBubbleView(
//             message: Message(
//                 id: UUID(),
//                 role: .assistant,
//                 content: "你好！我是 VoxAI，你的智能语音助手。",
//                 timestamp: Date(),
//                 status: .complete
//             )
//         )
//     }
//     .background(Color.auroraDeep)
// }
#endif
