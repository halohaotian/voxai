// ConversationRow.swift — VoxAI 对话列表行
// 64pt 行高：左 32pt 渐变 Circle + 标题/预览 + 右侧时间

import SwiftUI

struct ConversationRow: View {
    let conversation: Conversation

    private var previewText: String {
        if let last = conversation.messages.last {
            return last.content.isEmpty ? "..." : last.content
        }
        return "No messages yet"
    }

    var body: some View {
        HStack(spacing: Metrics.padding) {
            // 左侧渐变图标
            ZStack {
                Circle()
                    .fill(.assistantAvatar)
                    .frame(width: Metrics.assistantAvatarSize, height: Metrics.assistantAvatarSize)
                Image(systemName: "sparkle")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .shadow(color: .auroraPurple.opacity(0.3), radius: 6, y: 2)

            // 中间文字
            VStack(alignment: .leading, spacing: Metrics.paddingXS) {
                Text(conversation.title)
                    .font(.voxBodyLarge.weight(.semibold))
                    .foregroundStyle(.voxTextPrimary)
                    .lineLimit(1)

                Text(previewText)
                    .font(.voxBodySmall)
                    .foregroundStyle(.voxTextSecondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }

            Spacer()

            // 右侧时间
            Text(DateUtils.relativeShort(conversation.updatedAt))
                .font(.voxBodySmall)
                .foregroundStyle(.voxTextTertiary)
        }
        .padding(.horizontal, Metrics.padding)
        .padding(.vertical, Metrics.paddingS)
        .frame(minHeight: Metrics.listRowHeight)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(conversation.title)，\(previewText)")
    }
}

#if DEBUG
// Preview depends on Conversation model from Agent A.
// Uncomment after Agent A completes.
#endif
