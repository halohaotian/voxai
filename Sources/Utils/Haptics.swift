import Foundation
#if canImport(UIKit)
import UIKit
#endif

/// 触觉反馈工具。由 App 在启动时根据 AppSettings.hapticFeedbackEnabled 设置 isEnabled。
enum Haptics {

    /// 是否启用触觉反馈。由 RootView.onAppear 设置。
    static var isEnabled: Bool = true

    // MARK: - Impact Feedback

    /// 轻触反馈 — 普通按钮。
    static func tap() {
        guard isEnabled else { return }
        #if canImport(UIKit)
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred()
        #endif
    }

    /// 确认反馈 — 确认操作。
    static func confirm() {
        guard isEnabled else { return }
        #if canImport(UIKit)
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred()
        #endif
    }

    // MARK: - Notification Feedback

    /// 成功反馈 — 完成动作。
    static func success() {
        guard isEnabled else { return }
        #if canImport(UIKit)
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.success)
        #endif
    }

    /// 警告反馈。
    static func warning() {
        guard isEnabled else { return }
        #if canImport(UIKit)
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.warning)
        #endif
    }

    /// 错误反馈。
    static func error() {
        guard isEnabled else { return }
        #if canImport(UIKit)
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.error)
        #endif
    }

    // MARK: - Selection Feedback

    /// 选择反馈 — 切换选项。
    static func selection() {
        guard isEnabled else { return }
        #if canImport(UIKit)
        let generator = UISelectionFeedbackGenerator()
        generator.prepare()
        generator.selectionChanged()
        #endif
    }
}
