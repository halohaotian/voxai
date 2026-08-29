// AppSettings.swift — VoxAI Global Settings Model (Agent A)
// Owned by agent-A. Do not modify outside Models/Persistence scope.

import Foundation
import SwiftData

// MARK: - AppAppearance

/// Visual theme appearance options.
enum AppAppearance: String, Codable, Sendable, CaseIterable {
    case aurora    // Deep aurora (default)
    case midnight  // Pure deep space blue
    case dawn      // Warm dawn

    var displayName: String {
        switch self {
        case .aurora:   return "Aurora"
        case .midnight: return "Midnight"
        case .dawn:     return "Dawn"
        }
    }
}

// MARK: - SendConfirmMode

/// Voice send confirmation strategy (Part 3: smart pause + multi-modal confirm).
enum SendConfirmMode: String, Codable, Sendable, CaseIterable {
    case smart        // Smart pause + multi-modal confirm (default)
    case autoSilence  // Auto-send on silence
    case manual       // Manual review always

    var displayName: String {
        switch self {
        case .smart:       return "Smart Confirm"
        case .autoSilence: return "Auto-Send"
        case .manual:      return "Manual Review"
        }
    }

    var detail: String {
        switch self {
        case .smart:       return "Pause to preview, then say \"send it\" or tap. Keeps talking to append."
        case .autoSilence: return "Send the moment you pause. Fastest, but may misfire when you think out loud."
        case .manual:      return "Always show a preview. You must tap send — no auto-send."
        }
    }
}

// MARK: - AppSettings

/// Global app settings (singleton pattern via fixed UUID).
@Model
final class AppSettings {
    /// Fixed UUID to guarantee singleton behavior in SwiftData.
    @Attribute(.unique) var id: UUID

    /// AVSpeechSynthesisVoice identifier.
    var preferredVoiceID: String

    /// BCP 47 speech language code.
    var speechLanguage: String

    /// Haptic feedback toggle.
    var hapticFeedbackEnabled: Bool

    /// Auto-speak AI response toggle.
    var autoSpeakResponseEnabled: Bool

    /// Raw value of AppAppearance enum.
    var appearanceRaw: String

    /// Voice wake word toggle ("Hey VoxAI" hands-free activation).
    var voiceWakeEnabled: Bool

    /// Wake phrase the recognizer matches against.
    var wakeWord: String

    /// Raw value of SendConfirmMode enum.
    var sendConfirmModeRaw: String

    /// Silence duration (seconds) before triggering confirm/send.
    var silenceTimeoutSeconds: Double

    /// Raw value of AssistantCharacter enum (selected virtual character).
    var selectedCharacterRaw: String

    // MARK: Computed Properties

    var appearance: AppAppearance {
        get { AppAppearance(rawValue: appearanceRaw) ?? .aurora }
        set { appearanceRaw = newValue.rawValue }
    }

    var sendConfirmMode: SendConfirmMode {
        get { SendConfirmMode(rawValue: sendConfirmModeRaw) ?? .smart }
        set { sendConfirmModeRaw = newValue.rawValue }
    }

    var selectedCharacter: AssistantCharacter {
        get { AssistantCharacter(rawValue: selectedCharacterRaw) ?? .nova }
        set { selectedCharacterRaw = newValue.rawValue }
    }

    // MARK: Singleton UUID

    /// Fixed UUID for singleton guarantee.
    static let singletonUUID = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!

    // MARK: Defaults

    /// Default values reference.
    static let defaultVoiceID = "com.apple.voice.premium.en-US.Samantha"
    static let defaultSpeechLanguage = "en-US"
    /// Simple, single-word wake phrase — easier to pronounce reliably than "Hey VoxAI".
    static let defaultWakeWord = "VoxAI"

    // MARK: Init

    init(
        id: UUID = AppSettings.singletonUUID,
        preferredVoiceID: String = AppSettings.defaultVoiceID,
        speechLanguage: String = AppSettings.defaultSpeechLanguage,
        hapticFeedbackEnabled: Bool = true,
        autoSpeakResponseEnabled: Bool = true,
        appearance: AppAppearance = .aurora,
        voiceWakeEnabled: Bool = true,
        wakeWord: String = AppSettings.defaultWakeWord,
        sendConfirmMode: SendConfirmMode = .autoSilence,
        silenceTimeoutSeconds: Double = 1.5,
        selectedCharacter: AssistantCharacter = .nova
    ) {
        self.id = id
        self.preferredVoiceID = preferredVoiceID
        self.speechLanguage = speechLanguage
        self.hapticFeedbackEnabled = hapticFeedbackEnabled
        self.autoSpeakResponseEnabled = autoSpeakResponseEnabled
        self.appearanceRaw = appearance.rawValue
        self.voiceWakeEnabled = voiceWakeEnabled
        self.wakeWord = wakeWord
        self.sendConfirmModeRaw = sendConfirmMode.rawValue
        self.silenceTimeoutSeconds = silenceTimeoutSeconds
        self.selectedCharacterRaw = selectedCharacter.rawValue
    }
}
