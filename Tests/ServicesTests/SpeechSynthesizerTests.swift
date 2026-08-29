import XCTest
@testable import VoxAI

/// 测试 SpeechSynthesizer — speak/stop 不 crash。
/// 模拟器上 AVSpeechSynthesizer 应正常工作。
final class SpeechSynthesizerTests: XCTestCase {

    func testSpeechSynthesizerCreation() {
        let synthesizer = SpeechSynthesizer()
        XCTAssertNotNil(synthesizer, "SpeechSynthesizer 应能正常创建")
        XCTAssertEqual(synthesizer.state, .idle, "初始状态应为 idle")
        XCTAssertFalse(synthesizer.isSpeaking, "初始 isSpeaking 应为 false")
    }

    func testSpeakShortTextDoesNotCrash() async {
        let synthesizer = SpeechSynthesizer()

        // 用超时保护，避免测试挂住
        let result = await withTaskGroup(of: Bool.self) { group -> Bool in
            group.addTask {
                await synthesizer.speak(text: "你好", voiceID: "", language: "zh-CN")
                return true
            }

            group.addTask {
                try? await Task.sleep(nanoseconds: 5_000_000_000)
                synthesizer.stop()
                return false
            }

            let completed = await group.next() ?? false
            group.cancelAll()
            return completed
        }

        // 无论是否完成，不 crash 即通过
        XCTAssertTrue(true, "speak 应不 crash")
        _ = result
    }

    func testStopWithoutSpeakDoesNotCrash() {
        let synthesizer = SpeechSynthesizer()
        synthesizer.stop()
        XCTAssertTrue(true, "stop 应不 crash")
    }

    func testStopDuringSpeak() async {
        let synthesizer = SpeechSynthesizer()

        // 启动后立即停止
        Task {
            await synthesizer.speak(text: "这是一段较长的测试文本用于验证停止功能", voiceID: "", language: "zh-CN")
        }

        // 短暂等待后停止
        try? await Task.sleep(nanoseconds: 100_000_000)
        synthesizer.stop()

        // 不 crash 即通过
        XCTAssertTrue(true, "朗读中 stop 应不 crash")
    }
}
