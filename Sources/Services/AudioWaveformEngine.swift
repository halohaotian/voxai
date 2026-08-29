import Foundation
import AVFoundation

/// 实时音频波形数据源 — 驱动 WaveformView 渲染。
/// 通过 `feed(rms:)` 方法接收 SpeechRecognizer 推送的 RMS 数据，
/// 避免重复 installTap。
@MainActor
final class AudioWaveformEngine: ObservableObject {

    /// 最近 N 帧的归一化音频幅值（[0, 1]），驱动 UI 渲染。
    @Published private(set) var amplitudes: [Float]

    /// 当前窗口大小。
    private var windowSize: Int

    // MARK: - Init

    init(windowSize: Int = 64) {
        self.windowSize = windowSize
        self.amplitudes = Array(repeating: 0, count: windowSize)
    }

    // MARK: - Configuration

    /// 配置窗口大小（重置 amplitudes 数组）。
    func configure(windowSize: Int) {
        self.windowSize = windowSize
        self.amplitudes = Array(repeating: 0, count: windowSize)
    }

    // MARK: - Lifecycle

    /// 开始采集（重置 amplitudes）。
    func start() {
        amplitudes = Array(repeating: 0, count: windowSize)
    }

    /// 停止采集（清零 amplitudes）。
    func stop() {
        amplitudes = Array(repeating: 0, count: windowSize)
    }

    // MARK: - Data Feed

    /// 推送一帧 RMS 数据。
    /// 由 SpeechRecognizer 的 installTap 回调调用。
    func feed(rms: Float) {
        amplitudes.removeFirst()
        amplitudes.append(min(1.0, max(0.0, rms)))
    }
}
