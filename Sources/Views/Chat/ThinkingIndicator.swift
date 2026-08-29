// ThinkingIndicator.swift — VoxAI AI 思考指示器（Signature Moment #3）
// 三点呼吸 + AssistantAvatar 旋转

import SwiftUI

struct ThinkingIndicator: View {
    @State private var phase = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let timer = Timer.publish(every: 0.4, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(spacing: Metrics.paddingS) {
            AssistantAvatar(isThinking: true)

            HStack(spacing: Metrics.paddingS) {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(Color.auroraCyan)
                        .frame(width: 8, height: 8)
                        .scaleEffect(reduceMotion ? 1.0 : (phase == i ? 1.3 : 0.7))
                        .opacity(phase == i ? 1.0 : 0.35)
                        .animation(reduceMotion ? nil : .voxBouncy, value: phase)
                }
            }
            .padding(.horizontal, Metrics.paddingS)
            .padding(.vertical, Metrics.paddingS)
            .glassBackground(cornerRadius: Metrics.chipRadius)
        }
        .onReceive(timer) { _ in
            guard !reduceMotion else { return }
            withAnimation(.voxBouncy) {
                phase = (phase + 1) % 3
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("AI is thinking")
    }
}

#if DEBUG
#Preview {
    ThinkingIndicator()
        .padding()
        .background(Color.auroraDeep)
}
#endif
