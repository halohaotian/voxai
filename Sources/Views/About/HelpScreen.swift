// HelpScreen.swift — VoxAI In-App Tutorial & Help
// Comprehensive guide covering all core features for new and returning users.

import SwiftUI

struct HelpScreen: View {
    var body: some View {
        List {
            // MARK: - Getting Started
            Section {
                helpRow(
                    icon: "rocket.fill",
                    title: "Add a Provider",
                    detail: "Go to Settings, tap AI Provider, then Add New Provider."
                )
                helpRow(
                    icon: "key.fill",
                    title: "Paste Your API Key",
                    detail: "Copy your key from OpenAI, Anthropic, DeepSeek, or GLM dashboard and paste it in."
                )
                helpRow(
                    icon: "checkmark.seal.fill",
                    title: "Save & Start",
                    detail: "Tap Save. VoxAI verifies the key and you are ready to chat."
                )
            } header: {
                Text("Getting Started")
            }

            // MARK: - Text Chat
            Section {
                helpRow(
                    icon: "text.bubble.fill",
                    title: "Send a Message",
                    detail: "Type in the bar at the bottom of any conversation and tap the send button."
                )
            } header: {
                Text("Text Chat")
            }

            // MARK: - Voice Input
            Section {
                helpRow(
                    icon: "mic.fill",
                    title: "Start Speaking",
                    detail: "Tap the mic button to begin. Speak normally and your words appear on screen."
                )
                helpRow(
                    icon: "waveform.badge.checkmark",
                    title: "Smart Mode (Default)",
                    detail: "Pause for about 1.5 seconds and your message sends automatically with a 3-second countdown to confirm."
                )
                helpRow(
                    icon: "timer",
                    title: "Auto-Silence Mode",
                    detail: "Your message sends the moment you stop talking. No confirmation needed."
                )
                helpRow(
                    icon: "hand.tap.fill",
                    title: "Manual Mode",
                    detail: "You decide when to send. Tap the send button after you finish speaking."
                )
                helpRow(
                    icon: "switch.2",
                    title: "Switch Send Mode",
                    detail: "Go to Settings, then Voice Send Mode."
                )
            } header: {
                Text("Voice Input")
            }

            // MARK: - Voice Wake
            Section {
                helpRow(
                    icon: "mic.badge.xmark",
                    title: "Hands-Free Activation",
                    detail: "Enable Voice Wake in Settings. Then say \"Hey VoxAI\" from anywhere in the app to start a conversation."
                )
            } header: {
                Text("Voice Wake")
            }

            // MARK: - Voice Replies
            Section {
                helpRow(
                    icon: "speaker.wave.2.fill",
                    title: "Hear AI Responses",
                    detail: "Toggle Auto-Speak Responses in Settings. Each character has a unique voice."
                )
            } header: {
                Text("Voice Replies")
            }

            // MARK: - Characters
            Section {
                helpRow(
                    icon: "cat.fill",
                    title: "Nova",
                    detail: "A curious cat with a playful, energetic personality."
                )
                helpRow(
                    icon: "bird.fill",
                    title: "Orion",
                    detail: "A wise owl who offers thoughtful, measured responses."
                )
                helpRow(
                    icon: "tortoise.fill",
                    title: "Atlas",
                    detail: "A calm tortoise with a steady, patient demeanor."
                )
                helpRow(
                    icon: "sparkle",
                    title: "Luna",
                    detail: "A gentle butterfly with a warm, nurturing tone."
                )
                helpRow(
                    icon: "person.crop.circle.badge.questionmark",
                    title: "Switch Character",
                    detail: "Go to Settings, then Conversation Partner."
                )
            } header: {
                Text("Characters")
            }

            // MARK: - Switching Providers
            Section {
                helpRow(
                    icon: "arrow.triangle.swap",
                    title: "Add Multiple Providers",
                    detail: "Settings, AI Provider, then Manage to add more keys."
                )
                helpRow(
                    icon: "checkmark.circle.fill",
                    title: "Switch Active",
                    detail: "Tap Switch next to any provider to make it the one used for new conversations."
                )
            } header: {
                Text("Switching Providers")
            }

            // MARK: - Refresh Models
            Section {
                helpRow(
                    icon: "arrow.clockwise.circle.fill",
                    title: "Fetch Latest Models",
                    detail: "Tap the refresh icon next to the model name when adding or editing a provider to pull the latest models."
                )
            } header: {
                Text("Refresh Models")
            }

            // MARK: - Privacy
            Section {
                helpRow(
                    icon: "lock.shield.fill",
                    title: "On-Device Keychain",
                    detail: "Your API key is stored in Apple Keychain, readable only on this device."
                )
                helpRow(
                    icon: "network",
                    title: "Direct Connection",
                    detail: "Conversations go straight from this device to your chosen AI provider. No middleman server ever sees your data."
                )
            } header: {
                Text("Privacy")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.auroraDeep)
        .listStyle(.insetGrouped)
        .navigationTitle("Help & Tutorial")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Row Builder

    @ViewBuilder
    private func helpRow(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: Metrics.padding) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.auroraCyan)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.voxBodyMedium.weight(.semibold))
                    .foregroundStyle(.voxTextPrimary)

                Text(detail)
                    .font(.voxCaption)
                    .foregroundStyle(.voxTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .listRowBackground(
            RoundedRectangle(cornerRadius: Metrics.cardRadius)
                .fill(Color.auroraMid.opacity(0.5))
        )
        .listRowSeparator(.hidden)
        .padding(.vertical, Metrics.paddingXS)
    }
}

#Preview {
    NavigationStack {
        HelpScreen()
    }
    .preferredColorScheme(.dark)
}
