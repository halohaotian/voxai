// RootView.swift — VoxAI 根视图（Agent C 完整实现）
// 根据 providerStore.active 判断首次启动（→ APIKeySetupScreen）vs 正常进入（→ ConversationListScreen）
// 所有 store 通过 environmentObject 注入子视图
//
// Store 注入策略：
// VoxAIApp.swift 已通过 .modelContainer(modelContainer) 注入 SwiftData。
// RootView 通过 @Environment(\.modelContext) 获取 context，
// 在 .task 中调用各 Store 的 configure(modelContext:) 初始化数据。
// Store 的 init() 无参，configure 延迟注入 ModelContext。
// 这样 @StateObject 可以在 View init 中创建，符合 SwiftUI 生命周期。

import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @StateObject private var router = Router()
    @StateObject private var chatStore = ChatStore()
    @StateObject private var providerStore = ProviderStore()
    @StateObject private var settingsStore = SettingsStore()

    @State private var didConfigure = false

    var body: some View {
        ZStack {
            AuroraBackground()
                .ignoresSafeArea()

            if !didConfigure {
                // 配置中的 loading 态
                VStack(spacing: Metrics.padding) {
                    AssistantAvatar(isThinking: true)
                    Text("VoxAI")
                        .font(.voxDisplayLarge)
                        .foregroundStyle(.auroraMain)
                }
                .transition(.opacity.combined(with: .scale(scale: 0.9)))
            } else {
                navigationStack
            }
        }
        .animation(reduceMotion ? nil : .voxGentle, value: didConfigure)
        .environmentObject(router)
        .environmentObject(chatStore)
        .environmentObject(providerStore)
        .environmentObject(settingsStore)
        .task {
            configureStores()
        }
        .onAppear {
            Haptics.isEnabled = settingsStore.settings.hapticFeedbackEnabled
        }
        .onChange(of: settingsStore.settings.hapticFeedbackEnabled) { _, enabled in
            Haptics.isEnabled = enabled
        }
    }

    // MARK: - Navigation

    @ViewBuilder
    private var navigationStack: some View {
        NavigationStack(path: $router.path) {
            rootView
                .navigationDestination(for: Router.Route.self) { route in
                    destinationView(for: route)
                }
        }
        .transition(.opacity)
    }

    @ViewBuilder
    private var rootView: some View {
        if providerStore.active == nil {
            APIKeySetupScreen()
        } else {
            ConversationListScreen()
        }
    }

    // MARK: - Route Destinations

    @ViewBuilder
    private func destinationView(for route: Router.Route) -> some View {
        switch route {
        case .chat(let id):
            ChatScreen(conversationID: id)
        case .settings:
            SettingsScreen()
        case .apiKeySetup:
            APIKeySetupScreen()
        case .about:
            AboutScreen()
        case .voicePicker:
            // VoicePicker is a sub-view of SettingsScreen (Agent D)
            // Navigate to Settings which provides the VoicePicker link
            SettingsScreen()
        case .providerPicker:
            // Provider management is within SettingsScreen (Agent D)
            SettingsScreen()
        case .addProvider:
            // AddProviderSheet is a sheet, shown from SettingsScreen
            SettingsScreen()
        case .conversationList:
            ConversationListScreen()
        case .help:
            HelpScreen()
        }
    }

    // MARK: - Store Configuration

    private func configureStores() {
        // 用 modelContext 配置各 Store
        // Store 内部持有 modelContext 引用并加载初始数据
        chatStore.configure(modelContext: modelContext)
        providerStore.configure(modelContext: modelContext)
        settingsStore.configure(modelContext: modelContext)

        withAnimation(reduceMotion ? nil : .voxGentle) {
            didConfigure = true
        }

        #if DEBUG
        // Test-only: launch with `--route <settings|about|help|firstChat>` to deep-link for sim regression screenshots.
        if let routeArgIndex = ProcessInfo.processInfo.arguments.firstIndex(of: "--route"),
           routeArgIndex + 1 < ProcessInfo.processInfo.arguments.count {
            let target = ProcessInfo.processInfo.arguments[routeArgIndex + 1]
            switch target {
            case "settings": router.push(.settings)
            case "about": router.push(.about)
            case "help": router.push(.help)
            case "firstChat":
                if let conv = chatStore.conversations.first {
                    router.push(.chat(conversationID: conv.id))
                }
            default: break
            }
        }
        #endif
    }
}

#if DEBUG
// Preview depends on Models/Persistence from Agents A/B.
// Uncomment after all agents complete.
#endif
