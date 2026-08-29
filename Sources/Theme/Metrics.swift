// Metrics.swift — VoxAI 圆角与间距（Wave 1 主会话预写，chmod 444 锁定）
// 详见 docs/style-guide.md §4

import CoreGraphics

enum Metrics {
    // Corner radii
    static let cardRadius: CGFloat   = 20
    static let bubbleRadius: CGFloat = 18
    static let buttonRadius: CGFloat = 14
    static let chipRadius: CGFloat   = 10
    static let composerRadius: CGFloat = 28

    // Padding
    static let paddingXS: CGFloat = 4
    static let paddingS: CGFloat  = 8
    static let padding: CGFloat   = 16
    static let paddingL: CGFloat  = 24
    static let paddingXL: CGFloat = 32

    // Component sizes
    static let micButtonSize: CGFloat       = 60
    static let sendButtonSize: CGFloat      = 40
    static let composerHeight: CGFloat      = 56
    static let assistantAvatarSize: CGFloat = 32
    static let mainCTAHeight: CGFloat       = 48
    static let listRowHeight: CGFloat       = 64
    static let listRowHeightDetailed: CGFloat = 72

    // Limits
    static let userBubbleMaxWidthRatio: CGFloat    = 0.75
    static let assistantBubbleMaxWidthRatio: CGFloat = 0.80
    static let waveformBars: Int = 64
    static let waveformHeight: CGFloat = 48
}
