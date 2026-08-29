// ConversationListScreen.swift — VoxAI 对话列表主屏
// 顶部 "VoxAI" 大标题 + 极光渐变 + 新对话按钮
// List 显示所有对话（按 updatedAt 降序），左滑删除，点击进入聊天

import SwiftUI
import SwiftData

struct ConversationListScreen: View {
    @EnvironmentObject var chatStore: ChatStore
    @EnvironmentObject var providerStore: ProviderStore
    @EnvironmentObject var router: Router

    @State private var showingNewConversation = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var sortedConversations: [Conversation] {
        chatStore.conversations.sorted(by: { $0.updatedAt > $1.updatedAt })
    }

    var body: some View {
        ZStack {
            // 极光背景
            AuroraBackground()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // 顶部品牌区
                headerSection

                // 对话列表或空状态
                if sortedConversations.isEmpty {
                    Spacer()
                    EmptyStateView(
                        onStart: {
                            createNewConversation()
                        },
                        onHelp: {
                            router.push(.help)
                        }
                    )
                    Spacer()
                } else {
                    conversationList
                }
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                newConversationButton
            }
            ToolbarItem(placement: .topBarLeading) {
                settingsButton
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: Metrics.paddingXS) {
                Text("VoxAI")
                    .font(.voxDisplayLarge)
                    .foregroundStyle(.auroraMain)

                if let provider = providerStore.active {
                    HStack(spacing: Metrics.paddingXS) {
                        Circle()
                            .fill(Color.auroraTeal)
                            .frame(width: 6, height: 6)
                        Text(provider.displayName + " · " + provider.modelName)
                            .font(Font.voxBodySmall)
                            .foregroundStyle(Color.voxTextSecondary)
                    }
                }
            }
            Spacer()
        }
        .padding(.horizontal, Metrics.padding)
        .padding(.top, Metrics.paddingS)
        .padding(.bottom, Metrics.paddingS)
    }

    // MARK: - List

    private var conversationList: some View {
        List {
            ForEach(sortedConversations) { conv in
                ConversationRow(conversation: conv)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        Haptics.tap()
                        router.push(.chat(conversationID: conv.id))
                    }
            }
            .onDelete { indexSet in
                for index in indexSet {
                    let conv = sortedConversations[index]
                    Haptics.warning()
                    try? chatStore.delete(conversationID: conv.id)
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollIndicators(.hidden)
    }

    // MARK: - Toolbar Buttons

    private var newConversationButton: some View {
        Button {
            Haptics.confirm()
            createNewConversation()
        } label: {
            Image(systemName: "plus.message.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.auroraMain)
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: showingNewConversation)
        .accessibilityLabel("New conversation")
    }

    private var settingsButton: some View {
        Button {
            Haptics.tap()
            router.push(.settings)
        } label: {
            Image(systemName: "gearshape.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color.voxTextSecondary)
        }
        .sensoryFeedback(.impact(weight: .light), trigger: showingNewConversation)
        .accessibilityLabel("Settings")
    }

    // MARK: - Actions

    private func createNewConversation() {
        let conv = chatStore.createConversation(provider: providerStore.active)
        router.push(.chat(conversationID: conv.id))
    }
}

#if DEBUG
// Preview depends on Models/Persistence from Agents A/B.
// Uncomment after all agents complete.
#endif
