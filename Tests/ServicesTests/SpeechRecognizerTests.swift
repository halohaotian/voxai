import XCTest
@testable import VoxAI

/// 测试 SpeechRecognizer 权限和模拟器降级行为。
/// 注意：模拟器上 SFSpeechRecognizer 可能不可用，测试验证不 crash。
final class SpeechRecognizerTests: XCTestCase {

    func testSpeechRecognizerCreation() {
        let recognizer = SpeechRecognizer()
        XCTAssertNotNil(recognizer, "SpeechRecognizer 应能正常创建")
    }

    func testAudioLevelStreamExists() {
        let recognizer = SpeechRecognizer()
        // audioLevel 流应存在（即使未启动识别）
        // 订阅后不 crash 即通过
        let task = Task {
            var received = false
            for await _ in recognizer.audioLevel {
                received = true
                break
            }
            // 流可能立即结束（未启动），这是合法的
            _ = received
        }
        task.cancel()
    }

    func testStopWithoutStartDoesNotCrash() {
        let recognizer = SpeechRecognizer()
        // stop 在未 start 时调用不应 crash
        recognizer.stop()
    }

    func testStartTranscriptionInSimulatorGracefulDegradation() async {
        let recognizer = SpeechRecognizer()

        // 在模拟器上 SFSpeechRecognizer 可能不可用
        // startTranscription 应优雅降级（抛出 speechDenied），不 crash
        let stream = recognizer.startTranscription(locale: Locale(identifier: "zh-CN"))

        do {
            for try await _ in stream {
                // 如果有输出，说明模拟器支持语音识别
                break
            }
        } catch let error as VoxAIError {
            // speechDenied 是合法的模拟器降级行为
            switch error {
            case .speechDenied, .microphoneDenied:
                break // 预期行为
            default:
                XCTFail("不期望的错误：\(error)")
            }
        } catch {
            // 其他错误也可接受（模拟器权限问题）
        }
    }
}
