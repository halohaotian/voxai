// VoxAIApp.swift — App 入口（Wave 1 主会话预写，chmod 444 锁定）
// RootView 由 Agent C 实现（Sources/Views/Chat/RootView.swift）

import SwiftUI
import SwiftData

@main
struct VoxAIApp: App {
    /// SwiftData ModelContainer — 持久化 Conversation / Message / APIProviderConfig / AppSettings / ToolCall
    /// Agent A 在 Sources/Models/ 实现这些 @Model 类
    private let modelContainer: ModelContainer

    init() {
        modelContainer = Self.makeContainer()
    }

    /// 创建 ModelContainer，schema 迁移失败时清理不兼容的旧 store 后重试。
    /// 开发阶段 schema 变更频繁，容错避免 fatalError 卡死。
    private static func makeContainer() -> ModelContainer {
        let schema = Schema([
            Conversation.self, Message.self, APIProviderConfig.self,
            AppSettings.self, ToolCall.self
        ])
        do {
            return try ModelContainer(for: schema)
        } catch {
            // 旧 store schema 不兼容（如新增非可选字段）→ 删除旧 store 文件重试
            Self.removeDefaultStoreFiles()
            do {
                return try ModelContainer(for: schema)
            } catch {
                fatalError("VoxAI ModelContainer init failed after store reset: \(error)")
            }
        }
    }

    private static func removeDefaultStoreFiles() {
        guard let appSupport = FileManager.default.urls(
            for: .applicationSupportDirectory, in: .userDomainMask
        ).first else { return }
        let base = appSupport.appendingPathComponent("default.store")
        for suffix in ["", "-shm", "-wal"] {
            let url = URL(fileURLWithPath: base.path + suffix)
            try? FileManager.default.removeItem(at: url)
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
                .tint(.auroraCyan)
        }
        .modelContainer(modelContainer)
    }
}
