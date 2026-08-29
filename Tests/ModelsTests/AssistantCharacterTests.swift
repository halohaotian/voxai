// AssistantCharacterTests.swift — VoxAI AssistantCharacter Model Tests

import Testing
import Foundation
@testable import VoxAI

@Suite("AssistantCharacter Model Tests")
struct AssistantCharacterTests {

    // MARK: - Cases

    @Test("AssistantCharacter has 4 cases")
    func testAllCases() {
        #expect(AssistantCharacter.allCases.count == 4)
        #expect(AssistantCharacter.allCases.contains(.nova))
        #expect(AssistantCharacter.allCases.contains(.orion))
        #expect(AssistantCharacter.allCases.contains(.luna))
        #expect(AssistantCharacter.allCases.contains(.atlas))
    }

    @Test("AssistantCharacter raw value round trip")
    func testRawValueRoundTrip() {
        for character in AssistantCharacter.allCases {
            #expect(AssistantCharacter(rawValue: character.rawValue) == character)
        }
    }

    @Test("AssistantCharacter default is nova")
    func testDefault() {
        #expect(AssistantCharacter.default == .nova)
    }

    // MARK: - Display Metadata

    @Test("AssistantCharacter display names")
    func testDisplayNames() {
        #expect(AssistantCharacter.nova.displayName == "Nova")
        #expect(AssistantCharacter.orion.displayName == "Orion")
        #expect(AssistantCharacter.luna.displayName == "Luna")
        #expect(AssistantCharacter.atlas.displayName == "Atlas")
    }

    @Test("AssistantCharacter detail is non-empty")
    func testDetail() {
        for character in AssistantCharacter.allCases {
            #expect(!character.detail.isEmpty, "\(character.displayName) detail should not be empty")
        }
    }

    // MARK: - Personality

    @Test("AssistantCharacter system prompt contains name")
    func testSystemPromptContainsName() {
        for character in AssistantCharacter.allCases {
            #expect(character.systemPrompt.contains(character.displayName),
                    "systemPrompt must reference the character name for self-identification")
        }
    }

    @Test("AssistantCharacter system prompt is non-empty")
    func testSystemPromptNonEmpty() {
        for character in AssistantCharacter.allCases {
            #expect(character.systemPrompt.count >= 50, "systemPrompt should be substantive")
        }
    }

    // MARK: - Voice

    @Test("AssistantCharacter voice ID is non-empty")
    func testVoiceID() {
        for character in AssistantCharacter.allCases {
            #expect(!character.voiceID.isEmpty)
        }
    }

    @Test("AssistantCharacter speech language is non-empty")
    func testSpeechLanguage() {
        for character in AssistantCharacter.allCases {
            #expect(!character.speechLanguage.isEmpty)
            #expect(character.speechLanguage.contains("-"))
        }
    }

    // MARK: - Visual

    @Test("AssistantCharacter SF symbol name is non-empty")
    func testSFSymbol() {
        for character in AssistantCharacter.allCases {
            #expect(!character.sfSymbolName.isEmpty)
        }
    }

    @Test("AssistantCharacter emoji is exactly one character")
    func testEmoji() {
        for character in AssistantCharacter.allCases {
            #expect(character.emoji.count == 1, "emoji should be a single grapheme")
        }
    }

    @Test("AssistantCharacter greeting is non-empty")
    func testGreeting() {
        for character in AssistantCharacter.allCases {
            #expect(!character.greeting.isEmpty)
            #expect(character.greeting.contains(character.displayName) || character.greeting.count > 10)
        }
    }
}
