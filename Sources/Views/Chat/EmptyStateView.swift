// EmptyStateView.swift — VoxAI 空对话引导界面
// 居中动画 logo + 引导文案 + 极光背景持续流动

import SwiftUI

struct EmptyStateView: View {
    @State private var isAnimating = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var onStart: (() -> Void)? = nil
    var onHelp: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: Metrics.paddingL) {
            Spacer()

            // 动画 Logo
            ZStack {
                // 外层光晕
                Circle()
                    .fill(RadialGradient(
                        colors: [.auroraPurple.opacity(0.3), .clear],
                        center: .center,
                        startRadius: 10,
                        endRadius: 80
                    ))
                    .frame(width: 160, height: 160)
                    .scaleEffect(reduceMotion ? 1.0 : (isAnimating ? 1.1 : 0.9))
                    .opacity(isAnimating ? 0.6 : 0.3)
                    .animation(reduceMotion ? nil : .voxFlow, value: isAnimating)

                // 中心渐变球
                Circle()
                    .fill(.assistantAvatar)
                    .frame(width: 72, height: 72)
                    .shadow(color: .auroraPurple.opacity(0.5), radius: 20, y: 4)
                    .scaleEffect(reduceMotion ? 1.0 : (isAnimating ? 1.05 : 0.95))
                    .animation(reduceMotion ? nil : .voxBouncy.repeatForever(autoreverses: true), value: isAnimating)

                Image(systemName: "sparkle")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(.white)
            }

            VStack(spacing: Metrics.paddingS) {
                Text("VoxAI")
                    .font(.voxDisplayLarge)
                    .foregroundStyle(.auroraMain)

                Text("Voice · AI · Chat")
                    .font(.voxTitleMedium)
                    .foregroundStyle(.voxTextSecondary)

                Text("Tap the button below to start your first conversation")
                    .font(.voxBodyLarge)
                    .foregroundStyle(.voxTextTertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Metrics.paddingXL)
            }

            // 快捷提示
            VStack(alignment: .leading, spacing: Metrics.paddingS) {
                suggestionRow(icon: "text.bubble.fill", text: "Chat with me via text or voice")
                suggestionRow(icon: "waveform", text: "Press and hold the mic for voice input")
                suggestionRow(icon: "sparkles", text: "Supports tools like calculator, time, and more")
            }
            .padding(.top, Metrics.padding)

            Spacer()

            // 开始对话按钮
            if let onStart {
                Button {
                    Haptics.confirm()
                    onStart()
                } label: {
                    HStack(spacing: Metrics.paddingS) {
                        Image(systemName: "plus.message.fill")
                            .font(.system(size: 16, weight: .semibold))
                        Text("Start Chat")
                            .font(.voxBodyLarge.weight(.semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(height: Metrics.mainCTAHeight)
                    .frame(maxWidth: 220)
                    .background(
                        Capsule().fill(.auroraMain)
                    )
                    .shadow(color: .auroraPurple.opacity(0.4), radius: 12, y: 4)
                }
                .sensoryFeedback(.impact(weight: .medium), trigger: false)
                .padding(.bottom, Metrics.paddingL)
            }

            // How to use VoxAI button
            if let onHelp {
                Button {
                    Haptics.tap()
                    onHelp()
                } label: {
                    HStack(spacing: Metrics.paddingXS) {
                        Image(systemName: "questionmark.circle")
                            .font(.system(size: 14, weight: .semibold))
                        Text("How to use VoxAI")
                            .font(.voxBodyMedium.weight(.medium))
                    }
                    .foregroundStyle(.auroraCyan)
                }
                .padding(.bottom, Metrics.paddingXL)
            }
        }
        .onAppear {
            guard !reduceMotion else { return }
            isAnimating = true
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("VoxAI empty conversation, start your first conversation")
    }

    private func suggestionRow(icon: String, text: String) -> some View {
        HStack(spacing: Metrics.paddingS) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.auroraMain)
                .frame(width: 24)
            Text(text)
                .font(.voxBodyMedium)
                .foregroundStyle(.voxTextSecondary)
        }
    }
}

#if DEBUG
#Preview {
    ZStack {
        AuroraBackground()
        EmptyStateView(onStart: {})
    }
}
#endif
