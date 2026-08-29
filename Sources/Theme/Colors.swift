// Colors.swift — VoxAI 颜色定义（Wave 1 主会话预写，chmod 444 锁定）
// 详见 docs/style-guide.md §2

import SwiftUI

extension Color {
    // Backgrounds
    static let auroraDeep      = Color(red: 0.039, green: 0.055, blue: 0.153)  // #0A0E27
    static let auroraMid       = Color(red: 0.102, green: 0.122, blue: 0.227)  // #1A1F3A
    static let auroraElevated  = Color(red: 0.145, green: 0.169, blue: 0.302)  // #252B4D

    // Brand gradient endpoints
    static let auroraPurple    = Color(red: 0.616, green: 0.306, blue: 0.867)  // #9D4EDD
    static let auroraCyan      = Color(red: 0.000, green: 0.851, blue: 1.000)  // #00D9FF
    static let auroraPink      = Color(red: 1.000, green: 0.000, blue: 0.431)  // #FF006E

    // Status colors
    static let auroraTeal      = Color(red: 0.024, green: 0.839, blue: 0.627)  // #06D6A0
    static let auroraAmber     = Color(red: 1.000, green: 0.718, blue: 0.012)  // #FFB703

    // Text
    static let voxTextPrimary   = Color(red: 0.973, green: 0.976, blue: 0.980) // #F8F9FA
    static let voxTextSecondary = Color(red: 0.788, green: 0.804, blue: 0.831) // #C9CDD4
    static let voxTextTertiary  = Color(red: 0.478, green: 0.506, blue: 0.565) // #7A8190

    // Strokes
    static let glassStroke     = Color.white.opacity(0.12)
}

extension LinearGradient {
    /// 主品牌渐变（紫→青），135°
    static let auroraMain = LinearGradient(
        colors: [.auroraPurple, .auroraCyan],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// 警告/重要（粉→琥珀）
    static let auroraSunset = LinearGradient(
        colors: [.auroraPink, .auroraAmber],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// 用户消息气泡（青→蓝）
    static let messageUser = LinearGradient(
        colors: [.auroraTeal, .auroraCyan],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// AI 头像渐变（紫→粉）
    static let assistantAvatar = LinearGradient(
        colors: [.auroraPurple, .auroraPink],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

// Wave 3 集成修复：让 LinearGradient 静态属性可通过 ShapeStyle 类型推断访问
// 修复 .fill(.auroraMain) / .foregroundStyle(.assistantAvatar) 等用法
extension ShapeStyle where Self == LinearGradient {
    public static var auroraMain: LinearGradient { .auroraMain }
    public static var auroraSunset: LinearGradient { .auroraSunset }
    public static var messageUser: LinearGradient { .messageUser }
    public static var assistantAvatar: LinearGradient { .assistantAvatar }
}

// Wave 3 集成修复：让 Color 静态属性可通过 ShapeStyle 类型推断访问
// 修复 .foregroundStyle(.voxTextPrimary) 等用法
extension ShapeStyle where Self == Color {
    public static var auroraDeep: Color { .auroraDeep }
    public static var auroraMid: Color { .auroraMid }
    public static var auroraElevated: Color { .auroraElevated }
    public static var auroraPurple: Color { .auroraPurple }
    public static var auroraCyan: Color { .auroraCyan }
    public static var auroraPink: Color { .auroraPink }
    public static var auroraTeal: Color { .auroraTeal }
    public static var auroraAmber: Color { .auroraAmber }
    public static var voxTextPrimary: Color { .voxTextPrimary }
    public static var voxTextSecondary: Color { .voxTextSecondary }
    public static var voxTextTertiary: Color { .voxTextTertiary }
    public static var glassStroke: Color { .glassStroke }
}

extension RadialGradient {
    /// 主屏背景径向晕
    static let auroraMist = RadialGradient(
        colors: [Color.auroraPurple.opacity(0.55), Color.auroraMid.opacity(0.0)],
        center: .center,
        startRadius: 0,
        endRadius: 400
    )
}
