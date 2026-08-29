// Theme.swift — VoxAI 共享主题入口（Wave 1 主会话预写，chmod 444 锁定）
// 集中 re-export Colors / Typography / Motion / Metrics + 共享 modifiers

import SwiftUI

/// 玻璃磨砂背景（Liquid Glass 兼容封装）
struct GlassBackground: ViewModifier {
    let cornerRadius: CGFloat
    let tint: Color?

    init(cornerRadius: CGFloat = Metrics.cardRadius, tint: Color? = nil) {
        self.cornerRadius = cornerRadius
        self.tint = tint
    }

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .background(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Color.glassStroke, lineWidth: 0.5)
                )
                .overlay(
                    tint.map { t in
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(t.opacity(0.08))
                    }
                )
        } else {
            content
                .background(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(.ultraThinMaterial)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Color.glassStroke, lineWidth: 0.5)
                )
                .overlay(
                    tint.map { t in
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(t.opacity(0.08))
                    }
                )
        }
    }
}

extension View {
    func glassBackground(cornerRadius: CGFloat = Metrics.cardRadius, tint: Color? = nil) -> some View {
        modifier(GlassBackground(cornerRadius: cornerRadius, tint: tint))
    }

    /// 主品牌渐变文字
    func auroraGradientForeground() -> some View {
        self
            .foregroundStyle(.auroraMain)
    }
}

/// AI 头像（sparkle + 渐变圆 + 思考时旋转）
struct AssistantAvatar: View {
    var isThinking: Bool = false
    var size: CGFloat = Metrics.assistantAvatarSize

    var body: some View {
        ZStack {
            Circle()
                .fill(.assistantAvatar)
                .frame(width: size, height: size)
                .shadow(color: .auroraCyan.opacity(isThinking ? 0.6 : 0.2), radius: isThinking ? 20 : 8)
            Image(systemName: "sparkle")
                .font(.system(size: size * 0.5, weight: .semibold))
                .foregroundStyle(.white)
        }
        .rotationEffect(.degrees(isThinking ? 360 : 0))
        .animation(isThinking ? .voxOrbit : .default, value: isThinking)
    }
}

/// 极光背景（轻量版 — Agent C 实现完整版 AuroraBackground，这里只是基础占位）
struct AuroraBackgroundPlaceholder: View {
    var body: some View {
        ZStack {
            Color.auroraDeep.ignoresSafeArea()
            RadialGradient.auroraMist.ignoresSafeArea()
        }
    }
}
