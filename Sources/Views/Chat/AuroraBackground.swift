// AuroraBackground.swift — VoxAI 流动极光背景（Signature Moment #3）
// Canvas + TimelineView 绘制 3-5 个径向渐变光斑缓慢移动
// isThinking 时流速 2x，reduceMotion 时静态渲染

import SwiftUI

struct AuroraBackground: View {
    var isThinking: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // 光斑定义
    private struct Blob {
        let baseX: CGFloat
        let baseY: CGFloat
        let radius: CGFloat
        let color: Color
        let speed: Double
        let amplitude: CGFloat
        let phaseOffset: Double
    }

    private let blobs: [Blob] = [
        Blob(baseX: 0.25, baseY: 0.30, radius: 0.45, color: Color.auroraPurple, speed: 0.08, amplitude: 0.12, phaseOffset: 0),
        Blob(baseX: 0.75, baseY: 0.25, radius: 0.40, color: Color.auroraCyan,   speed: 0.06, amplitude: 0.10, phaseOffset: 1.5),
        Blob(baseX: 0.50, baseY: 0.75, radius: 0.50, color: Color.auroraPink,   speed: 0.05, amplitude: 0.14, phaseOffset: 3.0),
        Blob(baseX: 0.20, baseY: 0.80, radius: 0.35, color: Color.auroraCyan,   speed: 0.07, amplitude: 0.08, phaseOffset: 4.5),
        Blob(baseX: 0.85, baseY: 0.65, radius: 0.38, color: Color.auroraPurple, speed: 0.09, amplitude: 0.11, phaseOffset: 2.0),
    ]

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                drawBackground(context: context, size: size, timeline: timeline)
            }
        }
        .background(Color.auroraDeep)
        .ignoresSafeArea()
    }

    private func drawBackground(context: GraphicsContext, size: CGSize, timeline: TimelineViewDefaultContext) {
        // 底色
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .color(Color.auroraDeep)
        )

        let raw = timeline.date.timeIntervalSinceReferenceDate
        let t: Double = reduceMotion ? 0 : (isThinking ? raw * 2.0 : raw)

        for blob in blobs {
            let centerX: CGFloat
            let centerY: CGFloat

            if reduceMotion {
                centerX = blob.baseX * size.width
                centerY = blob.baseY * size.height
            } else {
                let phase = t * blob.speed + blob.phaseOffset
                centerX = (blob.baseX + CGFloat(sin(phase)) * blob.amplitude) * size.width
                centerY = (blob.baseY + CGFloat(cos(phase * 0.7)) * blob.amplitude) * size.height
            }

            let r = blob.radius * max(size.width, size.height)
            let center = CGPoint(x: centerX, y: centerY)
            let ellipseRect = CGRect(x: centerX - r, y: centerY - r, width: r * 2, height: r * 2)

            // 用径向渐变绘制光斑（GraphicsContext.Shading.radialGradient）
            let gradient = GraphicsContext.Shading.radialGradient(
                Gradient(colors: [blob.color.opacity(0.45), blob.color.opacity(0.15), Color.clear]),
                center: center,
                startRadius: 0,
                endRadius: r
            )
            context.fill(Path(ellipseIn: ellipseRect), with: gradient)
        }

        // 顶部径向晕叠加
        let mistCenter = CGPoint(x: size.width / 2, y: size.height / 2)
        let mistGradient = GraphicsContext.Shading.radialGradient(
            Gradient(colors: [Color.auroraPurple.opacity(0.12), Color.clear]),
            center: mistCenter,
            startRadius: 0,
            endRadius: size.width * 0.6
        )
        let _ = mistCenter
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: mistGradient
        )
    }
}

#if DEBUG
#Preview {
    AuroraBackground(isThinking: false)
}
#endif
