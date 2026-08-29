// Typography.swift — VoxAI 字体（Wave 1 主会话预写，chmod 444 锁定）
// 详见 docs/style-guide.md §3

import SwiftUI

extension Font {
    static let voxDisplayLarge = Font.system(size: 34, weight: .bold)
    static let voxTitleLarge   = Font.system(size: 28, weight: .bold)
    static let voxTitleMedium  = Font.system(size: 22, weight: .semibold)
    static let voxBodyLarge    = Font.system(size: 17, weight: .regular)
    static let voxBodyMedium   = Font.system(size: 15, weight: .regular)
    static let voxBodySmall    = Font.system(size: 13, weight: .regular)
    static let voxCaption      = Font.system(size: 12, weight: .regular)
    static let voxMono         = Font.system(size: 15, design: .monospaced)
}
