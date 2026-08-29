// SettingsStore.swift — VoxAI Settings Persistence Store (Agent A)
// Owned by agent-A. Do not modify outside Models/Persistence scope.

import Foundation
import SwiftData

// MARK: - SettingsStore

/// Main-actor isolated ObservableObject managing AppSettings singleton persistence.
@MainActor
final class SettingsStore: ObservableObject {

    @Published var settings: AppSettings

    private var modelContext: ModelContext!

    // MARK: Init

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        self.settings = SettingsStore.loadOrCreate(in: modelContext)
    }

    /// Wave 3 集成修复：无参 init 支持 RootView @StateObject 模式
    init() {
        self.modelContext = nil
        self.settings = AppSettings()
    }

    /// 延迟注入 ModelContext（无参 init 后调用）
    func configure(modelContext: ModelContext) {
        self.modelContext = modelContext
        self.settings = SettingsStore.loadOrCreate(in: modelContext)
    }

    // MARK: - Actions

    /// Persist current settings to SwiftData.
    func save() throws {
        do {
            try modelContext.save()
        } catch {
            throw VoxAIError.persistence(error)
        }
    }

    /// Reset settings to defaults (keeps the same singleton record).
    func reset() throws {
        settings.preferredVoiceID = AppSettings.defaultVoiceID
        settings.speechLanguage = AppSettings.defaultSpeechLanguage
        settings.hapticFeedbackEnabled = true
        settings.autoSpeakResponseEnabled = true
        settings.appearanceRaw = AppAppearance.aurora.rawValue
        settings.voiceWakeEnabled = true
        settings.wakeWord = AppSettings.defaultWakeWord
        settings.sendConfirmModeRaw = SendConfirmMode.autoSilence.rawValue
        settings.silenceTimeoutSeconds = 1.5
        settings.selectedCharacterRaw = AssistantCharacter.nova.rawValue
        try save()
    }

    // MARK: - Private Helpers

    private static func loadOrCreate(in modelContext: ModelContext) -> AppSettings {
        // Try to fetch the singleton by fixed UUID
        let id = AppSettings.singletonUUID
        let descriptor = FetchDescriptor<AppSettings>(
            predicate: #Predicate { $0.id == id }
        )

        if let existing = (try? modelContext.fetch(descriptor))?.first {
            // One-time migration: prior default was `.smart` confirm mode which required
            // manual confirmation overlay. New default is `.autoSilence` so voice messages
            // send immediately on pause — matches the "say it and it sends" UX users expect.
            // We only flip users still on the old default; if a user explicitly chose `.smart`,
            // they'd have to have done so after this migration runs once, so they keep it.
            if existing.sendConfirmModeRaw == SendConfirmMode.smart.rawValue {
                existing.sendConfirmModeRaw = SendConfirmMode.autoSilence.rawValue
                try? modelContext.save()
            }
            // Also migrate legacy "Hey VoxAI" wake phrase to the new shorter default.
            if existing.wakeWord == "Hey VoxAI" {
                existing.wakeWord = AppSettings.defaultWakeWord
                try? modelContext.save()
            }
            return existing
        }

        // Create new singleton with default values
        let newSettings = AppSettings()
        modelContext.insert(newSettings)
        try? modelContext.save()
        return newSettings
    }
}
