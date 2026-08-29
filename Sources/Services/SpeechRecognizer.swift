import Foundation
import Speech
import AVFoundation
import os

private let log = Logger(subsystem: "com.tenx.voxai", category: "SpeechRecognizer")

/// 语音识别器 — 封装 SFSpeechRecognizer + AVAudioEngine。
/// 在模拟器上 SFSpeechRecognizer 可能不可用，此时 startTranscription 抛出 speechDenied，
/// UI 层自动降级到文字输入。
final class SpeechRecognizer: NSObject, ObservableObject, @unchecked Sendable {

    // MARK: - Dependencies

    private let audioEngine: AVAudioEngine
    private var recognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    // MARK: - Audio Level Stream

    private var audioLevelContinuation: AsyncStream<Float>.Continuation?
    private lazy var audioLevelStream: AsyncStream<Float> = {
        AsyncStream { continuation in
            self.audioLevelContinuation = continuation
        }
    }()

    // MARK: - State

    private var isRunning = false
    private let stateQueue = DispatchQueue(label: "com.tenx.voxai.speech-recognizer")

    // MARK: - Init

    override init() {
        self.audioEngine = AVAudioEngine()
        super.init()
    }

    // MARK: - Permission

    /// 请求语音识别 + 麦克风权限。
    /// 失败时抛出 VoxAIError.speechDenied / .microphoneDenied。
    func requestAuthorization() async throws {
        log.info("requestAuthorization: requesting speech + mic permissions")

        // 请求语音识别权限
        let speechStatus: SFSpeechRecognizerAuthorizationStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }

        log.info("requestAuthorization: speech status = \(String(describing: speechStatus.rawValue))")

        guard speechStatus == .authorized else {
            log.error("requestAuthorization: speech recognition denied (status=\(speechStatus.rawValue))")
            throw VoxAIError.speechDenied
        }

        // 请求麦克风权限
        let micGranted: Bool = await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }

        log.info("requestAuthorization: mic granted = \(micGranted)")

        guard micGranted else {
            log.error("requestAuthorization: microphone permission denied")
            throw VoxAIError.microphoneDenied
        }
    }

    // MARK: - Transcription

    /// 开始语音识别，流式返回 partial + final 结果。
    /// 在模拟器上 SFSpeechRecognizer 不可用时抛出 speechDenied。
    func startTranscription(locale: Locale) -> AsyncThrowingStream<String, Error> {
        log.info("startTranscription: locale=\(locale.identifier)")

        return AsyncThrowingStream<String, Error> { continuation in
            Task {
                do {
                    // Check speech recognition authorization first
                    let speechAuthStatus = SFSpeechRecognizer.authorizationStatus()
                    log.info("startTranscription: speech auth status = \(speechAuthStatus.rawValue)")
                    guard speechAuthStatus == .authorized else {
                        log.error("startTranscription: speech recognition not authorized (status=\(speechAuthStatus.rawValue))")
                        continuation.finish(throwing: VoxAIError.speechDenied)
                        return
                    }

                    // Check microphone permission
                    let micAuthStatus = AVAudioApplication.shared.recordPermission
                    log.info("startTranscription: mic permission = \(micAuthStatus.rawValue)")
                    guard micAuthStatus == .granted else {
                        log.error("startTranscription: microphone permission not granted")
                        continuation.finish(throwing: VoxAIError.microphoneDenied)
                        return
                    }

                    let recognizer = SFSpeechRecognizer(locale: locale)

                    // 模拟器兼容：recognizer 为 nil 或不可用时降级
                    guard let recognizer, recognizer.isAvailable else {
                        log.error("startTranscription: SFSpeechRecognizer not available for locale \(locale.identifier)")
                        continuation.finish(throwing: VoxAIError.speechDenied)
                        return
                    }

                    // 配置音频会话
                    let audioSession = AVAudioSession.sharedInstance()
                    do {
                        try audioSession.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
                        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
                        log.info("startTranscription: audio session configured (.playAndRecord)")
                    } catch {
                        log.error("startTranscription: audio session config failed: \(error.localizedDescription)")
                        continuation.finish(throwing: error)
                        return
                    }

                    // 创建识别请求
                    let request = SFSpeechAudioBufferRecognitionRequest()
                    request.shouldReportPartialResults = true
                    request.addsPunctuation = true

                    // 保存状态
                    self.stateQueue.sync {
                        self.recognizer = recognizer
                        self.recognitionRequest = request
                        self.isRunning = true
                    }

                    // 安装 tap 计算音频电平（RMS）
                    let inputNode = self.audioEngine.inputNode
                    let recordingFormat = inputNode.outputFormat(forBus: 0)

                    inputNode.removeTap(onBus: 0)
                    inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
                        // 推送音频数据给识别请求
                        self?.recognitionRequest?.append(buffer)

                        // 计算 RMS
                        let level = Self.computeRMS(from: buffer)
                        self?.audioLevelContinuation?.yield(level)
                    }

                    // 启动音频引擎
                    self.audioEngine.prepare()
                    do {
                        try self.audioEngine.start()
                        log.info("startTranscription: audio engine started")
                    } catch {
                        log.error("startTranscription: audio engine start failed: \(error.localizedDescription)")
                        continuation.finish(throwing: error)
                        return
                    }

                    // 启动识别任务
                    let task = recognizer.recognitionTask(with: request) { result, error in
                        if let result {
                            let text = result.bestTranscription.formattedString
                            continuation.yield(text)

                            if result.isFinal {
                                log.info("startTranscription: recognition final result received")
                                continuation.finish()
                            }
                        }

                        if let error {
                            log.error("startTranscription: recognitionTask error: \(error.localizedDescription)")
                            continuation.finish(throwing: error)
                        }
                    }

                    self.stateQueue.sync {
                        self.recognitionTask = task
                    }

                    // 等待外部终止
                    continuation.onTermination = { @Sendable [weak self] _ in
                        self?.stop()
                    }

                } catch let error as VoxAIError {
                    log.error("startTranscription: VoxAIError: \(error.localizedDescription)")
                    continuation.finish(throwing: error)
                } catch {
                    log.error("startTranscription: unexpected error: \(error.localizedDescription)")
                    continuation.finish(throwing: VoxAIError.speechDenied)
                }
            }
        }
    }

    /// 停止语音识别。
    func stop() {
        log.info("stop: stopping speech recognition")

        stateQueue.sync {
            guard isRunning else { return }
            isRunning = false
        }

        audioEngine.inputNode.removeTap(onBus: 0)
        audioEngine.stop()

        recognitionTask?.cancel()
        recognitionTask = nil

        recognitionRequest?.endAudio()
        recognitionRequest = nil

        // 重置音频会话
        try? AVAudioSession.sharedInstance().setActive(
            false,
            options: .notifyOthersOnDeactivation
        )

        audioLevelContinuation?.finish()
    }

    // MARK: - Audio Level

    /// 实时音频电平（RMS 归一化 [0, 1]），用于波形动画。
    /// 在 startTranscription 之前订阅；stop 后关闭流。
    var audioLevel: AsyncStream<Float> {
        audioLevelStream
    }

    // MARK: - RMS Computation

    /// 从 AVAudioPCMBuffer 计算 RMS，归一化到 [0, 1]。
    private static func computeRMS(from buffer: AVAudioPCMBuffer) -> Float {
        guard let channelData = buffer.floatChannelData else {
            // 非 float 格式，尝试用 Int16 数据
            if let int16Data = buffer.int16ChannelData {
                let frameLength = Int(buffer.frameLength)
                var sum: Float = 0
                for i in 0..<frameLength {
                    let sample = Float(int16Data[0][i]) / Float(Int16.max)
                    sum += sample * sample
                }
                let rms = sqrt(sum / Float(max(1, frameLength)))
                return min(1.0, rms * 3.0) // 放大系数
            }
            return 0
        }

        let frameLength = Int(buffer.frameLength)
        var sum: Float = 0
        for i in 0..<frameLength {
            let sample = channelData[0][i]
            sum += sample * sample
        }
        let rms = sqrt(sum / Float(max(1, frameLength)))
        return min(1.0, rms * 3.0) // 放大系数使波形更明显
    }
}
