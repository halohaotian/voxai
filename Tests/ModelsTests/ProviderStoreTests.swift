// ProviderStoreTests.swift — VoxAI ProviderStore Persistence Tests (Agent A)

import Testing
import Foundation
import SwiftData
@testable import VoxAI

@MainActor
@Suite("ProviderStore Tests")
struct ProviderStoreTests {

    // MARK: - Helpers

    private func makeStore() throws -> ProviderStore {
        let container = try ModelContainer(
            for: Conversation.self, Message.self, APIProviderConfig.self, AppSettings.self, ToolCall.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)
        return ProviderStore(modelContext: context)
    }

    // MARK: - Add Provider

    @Test("Add provider")
    func testAddProvider() throws {
        let store = try makeStore()
        #expect(store.providers.isEmpty)
        #expect(store.activeProviderID == nil)

        let provider = APIProviderConfig(
            provider: .openai,
            displayName: "My OpenAI",
            apiKeyRef: "apikey-abc"
        )
        try store.add(provider)

        #expect(store.providers.count == 1)
        #expect(store.providers.first?.displayName == "My OpenAI")
    }

    @Test("First provider auto-activates")
    func testFirstProviderAutoActivate() throws {
        let store = try makeStore()
        let provider = APIProviderConfig(
            provider: .openai,
            displayName: "First",
            apiKeyRef: "ref1"
        )
        try store.add(provider)

        #expect(store.activeProviderID == provider.id)
        #expect(store.active?.id == provider.id)
    }

    // MARK: - Set Active

    @Test("Set active switches exclusive")
    func testSetActiveExclusive() throws {
        let store = try makeStore()

        let p1 = APIProviderConfig(provider: .openai, displayName: "P1", apiKeyRef: "ref1")
        let p2 = APIProviderConfig(provider: .anthropic, displayName: "P2", apiKeyRef: "ref2")

        try store.add(p1)
        try store.add(p2)

        // p1 should still be active
        #expect(store.activeProviderID == p1.id)

        // Switch to p2
        try store.setActive(p2.id)
        #expect(store.activeProviderID == p2.id)
        #expect(store.active?.displayName == "P2")

        // Verify p1 is no longer active
        let p1Refreshed = store.providers.first { $0.id == p1.id }
        #expect(p1Refreshed?.isActive == false)
    }

    @Test("Active provider returns nil when none active")
    func testActiveNilWhenEmpty() throws {
        let store = try makeStore()
        #expect(store.active == nil)
        #expect(store.activeProviderID == nil)
    }

    // MARK: - Remove Provider

    @Test("Remove provider")
    func testRemoveProvider() throws {
        let store = try makeStore()

        let p1 = APIProviderConfig(provider: .openai, displayName: "P1", apiKeyRef: "ref1")
        try store.add(p1)

        #expect(store.providers.count == 1)

        try store.remove(p1.id)
        #expect(store.providers.isEmpty)
        #expect(store.activeProviderID == nil)
    }

    @Test("Remove active provider auto-activates next")
    func testRemoveActiveAutoActivate() throws {
        let store = try makeStore()

        let p1 = APIProviderConfig(provider: .openai, displayName: "P1", apiKeyRef: "ref1")
        let p2 = APIProviderConfig(provider: .anthropic, displayName: "P2", apiKeyRef: "ref2")

        try store.add(p1)
        try store.add(p2)

        // p1 is active; remove it
        try store.remove(p1.id)

        // p2 should now be active
        #expect(store.providers.count == 1)
        #expect(store.activeProviderID == p2.id)
    }

    @Test("Remove last provider clears active")
    func testRemoveLastClearsActive() throws {
        let store = try makeStore()

        let p1 = APIProviderConfig(provider: .openai, displayName: "P1", apiKeyRef: "ref1")
        try store.add(p1)

        try store.remove(p1.id)
        #expect(store.providers.isEmpty)
        #expect(store.activeProviderID == nil)
    }

    // MARK: - Update Provider

    @Test("Update provider display name")
    func testUpdateProvider() throws {
        let store = try makeStore()

        let p1 = APIProviderConfig(provider: .openai, displayName: "Original", apiKeyRef: "ref1")
        try store.add(p1)

        p1.displayName = "Updated Name"
        try store.update(p1)

        let updated = store.providers.first { $0.id == p1.id }
        #expect(updated?.displayName == "Updated Name")
    }

    // MARK: - Multiple Providers

    @Test("Multiple providers only one active")
    func testMultipleProvidersOneActive() throws {
        let store = try makeStore()

        let p1 = APIProviderConfig(provider: .openai, displayName: "P1", apiKeyRef: "ref1")
        let p2 = APIProviderConfig(provider: .deepseek, displayName: "P2", apiKeyRef: "ref2")
        let p3 = APIProviderConfig(provider: .glm, displayName: "P3", apiKeyRef: "ref3")

        try store.add(p1)
        try store.add(p2)
        try store.add(p3)

        let activeCount = store.providers.filter { $0.isActive }.count
        #expect(activeCount == 1)
        #expect(store.activeProviderID == p1.id) // first added stays active
    }
}
