// WaveformView.swift — VoxAI 实时声波可视化（Signature Moment #2）
// Canvas 绘制 64 根竖条，高度绑定 AudioWaveformEngine.amplitudes

import SwiftUI

struct WaveformView: View {
    @ObservedObject var engine: AudioWaveformEngine

    var body: some View {
        Canvas { context, size in
            let barCount = Metrics.waveformBars
            let totalGap: CGFloat = 2 // 间距
            let barWidth = (size.width - CGFloat(barCount - 1) * totalGap) / CGFloat(barCount)
            let amps = engine.amplitudes

            for i in 0..<barCount {
                let amp: CGFloat
                if i < amps.count {
                    amp = CGFloat(amps[i])
                } else {
                    // 静默时显示低高度底线
                    amp = 0.05
                }

                let barHeight = max(amp * size.height, 3)
                let x = CGFloat(i) * (barWidth + totalGap)
                let y = (size.height - barHeight) / 2
                let rect = CGRect(x: x, y: y, width: barWidth, height: barHeight)

                // 从中间向两端渐变色（GraphicsContext 接受 Gradient）
                let gradient = Gradient(colors: [.auroraCyan, .auroraPurple])
                context.fill(
                    Path(roundedRect: rect, cornerRadius: barWidth / 2),
                    with: .linearGradient(gradient, startPoint: CGPoint(x: 0, y: size.height), endPoint: CGPoint(x: 0, y: 0))
                )
            }
        }
        .frame(height: Metrics.waveformHeight)
    }
}

#if DEBUG
// Preview depends on AudioWaveformEngine from Agent B.
// Uncomment after Agent B completes:
// #Preview {
//     WaveformView(engine: AudioWaveformEngine())
// }
#endif
