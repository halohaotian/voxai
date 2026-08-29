// ProviderStore.swift — VoxAI Provider Persistence Store (Agent A)
// Owned by agent-A. Do not modify outside Models/Persistence scope.

import Foundation
import SwiftData

// MARK: - ProviderStore

/// Main-actor isolated ObservableObject managing APIProviderConfig persistence.
@MainActor
final class ProviderStore: ObservableObject {

    @Published private(set) var providers: [APIProviderConfig] = []
    @Published private(set) var activeProviderID: UUID?

    private var modelContext: ModelContext!

    // MARK: Init

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadProviders()
    }

    /// Wave 3 集成修复：无参 init 支持 RootView @StateObject 模式
    init() {
        self.modelContext = nil
    }

    /// 延迟注入 ModelContext（无参 init 后调用）
    func configure(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadProviders()
    }

    // MARK: - CRUD

    /// Add a new provider config. If it's the first provider, auto-activate it.
    func add(_ provider: APIProviderConfig) throws {
        modelContext.insert(provider)
        try save()
        // 必须先刷新 self.providers 才能让后续 setActive 遍历到新 provider
        loadProviders()

        // Auto-activate if this is the first provider or none is active
        if providers.count == 1 || providers.allSatisfy({ !$0.isActive }) {
            try setActive(provider.id)
        }
    }

    /// Update an existing provider config.
    func update(_ provider: APIProviderConfig) throws {
        // SwiftData tracks changes automatically; just save
        try save()
        loadProviders()
    }

    /// Remove a provider config. If it was active, deactivate.
    func remove(_ id: UUID) throws {
        guard let provider = findProvider(by: id) else {
            throw VoxAIError.persistence(NSError(domain: "ProviderStore", code: 404, userInfo: [
                NSLocalizedDescriptionKey: "Provider not found: \(id)"
            ]))
        }

        let wasActive = provider.isActive
        modelContext.delete(provider)
        try save()
        // 刷新本地数组，移除被删除的 provider，避免后续引用悬挂
        loadProviders()

        if wasActive {
            // Auto-activate the first remaining provider, if any
            if let first = providers.first {
                try setActive(first.id)
            } else {
                activeProviderID = nil
            }
        }
    }

    /// Set a provider as the sole active provider.
    func setActive(_ id: UUID) throws {
        // Deactivate all
        for provider in providers {
            provider.isActive = (provider.id == id)
        }
        try save()
        activeProviderID = id
        loadProviders()
    }

    // MARK: - Accessors

    /// Currently active provider config, or nil if none.
    var active: APIProviderConfig? {
        providers.first { $0.isActive }
    }

    // MARK: - Private Helpers

    private func loadProviders() {
        let descriptor = FetchDescriptor<APIProviderConfig>(
            sortBy: [SortDescriptor(\.displayName)]
        )
        providers = (try? modelContext.fetch(descriptor)) ?? []
        activeProviderID = providers.first { $0.isActive }?.id
    }

    private func findProvider(by id: UUID) -> APIProviderConfig? {
        let descriptor = FetchDescriptor<APIProviderConfig>(
            predicate: #Predicate { $0.id == id }
        )
        return try? modelContext.fetch(descriptor).first
    }

    @discardableResult
    private func save() throws {
        do {
            try modelContext.save()
            return
        } catch {
            throw VoxAIError.persistence(error)
        }
    }
}
