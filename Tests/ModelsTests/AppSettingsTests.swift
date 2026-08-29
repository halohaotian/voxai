// AppSettingsTests.swift — VoxAI AppSettings Model Tests

import Testing
import Foundation
import SwiftData
@testable import VoxAI

@Suite("AppSettings Model Tests")
struct AppSettingsTests {

    // MARK: - Singleton UUID

    @Test("AppSettings singleton UUID is fixed")
    func testSingletonUUID() {
        #expect(AppSettings.singletonUUID == UUID(uuidString: "00000000-0000-0000-0000-000000000000")!)
    }

    @Test("AppSettings init uses singleton UUID by default")
    func testInitUsesSingletonUUID() {
        let settings = AppSettings()
        #expect(settings.id == AppSettings.singletonUUID)
    }

    // MARK: - Default Values

    @Test("AppSettings default voice ID")
    func testDefaultVoiceID() {
        let settings = AppSettings()
        #expect(settings.preferredVoiceID == AppSettings.defaultVoiceID)
        #expect(settings.preferredVoiceID == "com.apple.voice.premium.en-US.Samantha")
    }

    @Test("AppSettings default speech language")
    func testDefaultSpeechLanguage() {
        let settings = AppSettings()
        #expect(settings.speechLanguage == AppSettings.defaultSpeechLanguage)
        #expect(settings.speechLanguage == "en-US")
    }

    @Test("AppSettings default haptic enabled")
    func testDefaultHaptic() {
        let settings = AppSettings()
        #expect(settings.hapticFeedbackEnabled == true)
    }

    @Test("AppSettings default auto-speak enabled")
    func testDefaultAutoSpeak() {
        let settings = AppSettings()
        #expect(settings.autoSpeakResponseEnabled == true)
    }

    @Test("AppSettings default appearance")
    func testDefaultAppearance() {
        let settings = AppSettings()
        #expect(settings.appearance == .aurora)
    }

    // MARK: - Voice Wake Defaults

    @Test("AppSettings default voice wake enabled")
    func testDefaultVoiceWakeEnabled() {
        let settings = AppSettings()
        #expect(settings.voiceWakeEnabled == true)
    }

    @Test("AppSettings default wake word")
    func testDefaultWakeWord() {
        let settings = AppSettings()
        #expect(settings.wakeWord == AppSettings.defaultWakeWord)
        #expect(settings.wakeWord == "VoxAI")
    }

    @Test("AppSettings default send confirm mode")
    func testDefaultSendConfirmMode() {
        let settings = AppSettings()
        #expect(settings.sendConfirmMode == .autoSilence)
    }

    @Test("AppSettings default silence timeout")
    func testDefaultSilenceTimeout() {
        let settings = AppSettings()
        #expect(settings.silenceTimeoutSeconds == 1.5)
    }

    @Test("AppSettings default selected character")
    func testDefaultSelectedCharacter() {
        let settings = AppSettings()
        #expect(settings.selectedCharacter == .nova)
        #expect(settings.selectedCharacterRaw == "nova")
    }

    @Test("AppSettings selected character setter")
    func testSelectedCharacterSetter() {
        let settings = AppSettings()
        settings.selectedCharacter = .orion
        #expect(settings.selectedCharacterRaw == "orion")
        #expect(settings.selectedCharacter == .orion)

        settings.selectedCharacter = .luna
        #expect(settings.selectedCharacterRaw == "luna")

        settings.selectedCharacter = .atlas
        #expect(settings.selectedCharacterRaw == "atlas")
    }

    @Test("AppSettings invalid character raw falls back to nova")
    func testSelectedCharacterInvalidRaw() {
        let settings = AppSettings()
        settings.selectedCharacterRaw = "bogus"
        #expect(settings.selectedCharacter == .nova)
    }

    // MARK: - Appearance Enum

    @Test("AppAppearance all cases")
    func testAppearanceCases() {
        #expect(AppAppearance.allCases.count == 3)
        #expect(AppAppearance.allCases.contains(.aurora))
        #expect(AppAppearance.allCases.contains(.midnight))
        #expect(AppAppearance.allCases.contains(.dawn))
    }

    @Test("AppAppearance display names")
    func testAppearanceDisplayNames() {
        #expect(AppAppearance.aurora.displayName == "Aurora")
        #expect(AppAppearance.midnight.displayName == "Midnight")
        #expect(AppAppearance.dawn.displayName == "Dawn")
    }

    // MARK: - SendConfirmMode Enum

    @Test("SendConfirmMode all cases")
    func testSendConfirmModeCases() {
        #expect(SendConfirmMode.allCases.count == 3)
        #expect(SendConfirmMode.allCases.contains(.smart))
        #expect(SendConfirmMode.allCases.contains(.autoSilence))
        #expect(SendConfirmMode.allCases.contains(.manual))
    }

    @Test("SendConfirmMode display names")
    func testSendConfirmModeDisplayNames() {
        #expect(SendConfirmMode.smart.displayName == "Smart Confirm")
        #expect(SendConfirmMode.autoSilence.displayName == "Auto-Send")
        #expect(SendConfirmMode.manual.displayName == "Manual Review")
    }

    @Test("SendConfirmMode raw value round trip")
    func testSendConfirmModeRoundTrip() {
        for mode in SendConfirmMode.allCases {
            #expect(SendConfirmMode(rawValue: mode.rawValue) == mode)
        }
    }

    // MARK: - Appearance Setter

    @Test("AppSettings appearance setter")
    func testAppearanceSetter() {
        let settings = AppSettings()
        settings.appearance = .midnight
        #expect(settings.appearanceRaw == "midnight")
        #expect(settings.appearance == .midnight)

        settings.appearance = .dawn
        #expect(settings.appearanceRaw == "dawn")
        #expect(settings.appearance == .dawn)
    }

    // MARK: - SendConfirmMode Setter

    @Test("AppSettings sendConfirmMode setter")
    func testSendConfirmModeSetter() {
        let settings = AppSettings()
        settings.sendConfirmMode = .autoSilence
        #expect(settings.sendConfirmModeRaw == "autoSilence")
        #expect(settings.sendConfirmMode == .autoSilence)

        settings.sendConfirmMode = .manual
        #expect(settings.sendConfirmModeRaw == "manual")
        #expect(settings.sendConfirmMode == .manual)
    }

    @Test("AppSettings sendConfirmMode invalid raw falls back to smart")
    func testSendConfirmModeInvalidRaw() {
        let settings = AppSettings()
        settings.sendConfirmModeRaw = "bogus"
        #expect(settings.sendConfirmMode == .smart)
    }

    // MARK: - Custom Init

    @Test("AppSettings custom init")
    func testCustomInit() {
        let settings = AppSettings(
            preferredVoiceID: "com.apple.voice.enhanced.en-US.Samantha",
            speechLanguage: "en-US",
            hapticFeedbackEnabled: false,
            autoSpeakResponseEnabled: false,
            appearance: .midnight,
            voiceWakeEnabled: false,
            wakeWord: "VoxAI",
            sendConfirmMode: .manual,
            silenceTimeoutSeconds: 2.5
        )
        #expect(settings.preferredVoiceID == "com.apple.voice.enhanced.en-US.Samantha")
        #expect(settings.speechLanguage == "en-US")
        #expect(settings.hapticFeedbackEnabled == false)
        #expect(settings.autoSpeakResponseEnabled == false)
        #expect(settings.appearance == .midnight)
        #expect(settings.voiceWakeEnabled == false)
        #expect(settings.wakeWord == "VoxAI")
        #expect(settings.sendConfirmMode == .manual)
        #expect(settings.silenceTimeoutSeconds == 2.5)
    }

    // MARK: - Codable Round Trip

    @Test("AppSettings persistence with SwiftData")
    func testSwiftDataPersistence() throws {
        let container = try ModelContainer(
            for: AppSettings.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = ModelContext(container)

        let settings = AppSettings()
        context.insert(settings)
        try context.save()

        let targetID = AppSettings.singletonUUID
        let descriptor = FetchDescriptor<AppSettings>(
            predicate: #Predicate { $0.id == targetID }
        )
        let fetched = try context.fetch(descriptor)
        #expect(fetched.count == 1)
        #expect(fetched.first?.preferredVoiceID == AppSettings.defaultVoiceID)
        #expect(fetched.first?.wakeWord == AppSettings.defaultWakeWord)
        #expect(fetched.first?.sendConfirmMode == .autoSilence)
    }
}
