// Router.swift — 导航路由（Wave 1 主会话预写骨架 + Agent C 完善，chmod 444 锁定）
// Agent C 不重写本文件，仅在 Sources/Views/Chat/RootView.swift 中使用 Router

import SwiftUI

@MainActor
final class Router: ObservableObject {
    @Published var path = NavigationPath()
    @Published var root: Route = .conversationList

    enum Route: Hashable {
        case conversationList
        case chat(conversationID: UUID)
        case settings
        case apiKeySetup
        case about
        case voicePicker
        case providerPicker
        case addProvider
        case help
    }

    func push(_ route: Route) {
        path.append(route)
    }

    func pop() {
        if !path.isEmpty {
            path.removeLast()
        }
    }

    func popToRoot() {
        path = NavigationPath()
    }

    func replace(_ route: Route) {
        path = NavigationPath()
        path.append(route)
    }

    func setRoot(_ route: Route) {
        root = route
        path = NavigationPath()
    }
}
