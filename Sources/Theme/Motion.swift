// Motion.swift — VoxAI 动画曲线（Wave 1 主会话预写，chmod 444 锁定）
// 详见 docs/style-guide.md §5
// 规则：所有动画必须使用本文件定义的曲线，禁止裸用 .easeIn/.linear

import SwiftUI

extension Animation {
    /// 默认过渡
    static let voxSpring    = Animation.spring(response: 0.4, dampingFraction: 0.7)
    /// 快速切换（选项卡、开关）
    static let voxSnappy    = Animation.spring(response: 0.3, dampingFraction: 0.7)
    /// 弹性反馈（按住麦克风）
    static let voxBouncy    = Animation.spring(response: 0.5, dampingFraction: 0.6)
    /// 大屏切换（push/pop）
    static let voxGentle    = Animation.spring(response: 0.6, dampingFraction: 0.85)
    /// 按钮按下涟漪
    static let voxRipple    = Animation.spring(response: 0.3, dampingFraction: 0.5)
    /// 极光背景流动（持续循环）
    static let voxFlow      = Animation.easeInOut(duration: 2.0).repeatForever(autoreverses: true)
    /// 极光加速（AI 思考时）
    static let voxFlowFast  = Animation.easeInOut(duration: 1.0).repeatForever(autoreverses: true)
    /// AI 头像旋转
    static let voxOrbit     = Animation.linear(duration: 8.0).repeatForever(autoreverses: false)
}
