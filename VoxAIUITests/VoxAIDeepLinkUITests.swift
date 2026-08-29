import XCTest

// 真机 UI 断言验证:VoxAI 是 push-based 架构(Router + NavigationPath,非 TabView)。
// 首次启动(无 provider) → APIKeySetupScreen(navigationTitle "Set Up AI Provider")
// 已配置 → ConversationListScreen(toolbar Text "VoxAI")
// Cold launch 测试:断言任一主元素渲染,证明 app 不 crash 且 UI 可用。
final class VoxAIDeepLinkUITests: XCTestCase {

    func testColdLaunchRendersWithoutCrash() {
        let app = XCUIApplication()
        app.launch()
        _ = app.wait(for: .runningForeground, timeout: 10)

        // 容错:首次启动进 onboarding("Set Up AI Provider"),已配置进 ConversationList("VoxAI" toolbar text)
        let setupNav = app.navigationBars["Set Up AI Provider"]
        let voxText = app.staticTexts["VoxAI"]

        let setupAppeared = setupNav.waitForExistence(timeout: 15)
        let voxAppeared = voxText.waitForExistence(timeout: 5)

        XCTAssertTrue(setupAppeared || voxAppeared,
                      "App should render either onboarding (Set Up AI Provider) or main screen (VoxAI) on cold launch")
    }

    func testAppStaysRunning() {
        let app = XCUIApplication()
        app.launch()
        _ = app.wait(for: .runningForeground, timeout: 10)
        // 等 3 秒确认 app 不 crash 退出
        sleep(3)
        XCTAssertEqual(app.state, .runningForeground, "App should stay in foreground without crashing")
    }
}
