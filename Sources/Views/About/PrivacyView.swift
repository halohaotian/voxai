// PrivacyView.swift — VoxAI Privacy Policy (Agent D)
// Pure text ScrollView. Clear, honest privacy disclosure.

import SwiftUI

struct PrivacyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Metrics.paddingL) {
                // Header
                VStack(spacing: Metrics.paddingS) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(.auroraTeal)

                    Text("Privacy Policy")
                        .font(.voxTitleLarge)
                        .kerning(0.2)
                        .foregroundStyle(.voxTextPrimary)

                    Text("VoxAI Privacy First · Zero Data Collection")
                        .font(.voxBodyMedium)
                        .foregroundStyle(.voxTextSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, Metrics.padding)

                // Section: Data Collection
                privacySection(
                    icon: "hand.raised.fill",
                    title: "Data Collection",
                    color: .auroraTeal
                ) {
                    Text("VoxAI does not collect any user data.")
                    Text("We do not operate any servers to receive or store your information. No analytics, no tracking, no ads.")
                }

                // Section: API Key
                privacySection(
                    icon: "key.fill",
                    title: "API Key Security",
                    color: .auroraCyan
                ) {
                    Text("Your API Key is stored only in the device's Apple Keychain, protected by hardware-level encryption.")
                    Text("The key never appears in SwiftData, UserDefaults, or any logs. It is retrieved from Keychain when sending API requests and immediately released from memory after use.")
                    Text("Your API Key is used solely to communicate directly with the AI provider of your choice.")
                }

                // Section: Conversation History
                privacySection(
                    icon: "bubble.left.and.bubble.right.fill",
                    title: "Conversation History",
                    color: .auroraPurple
                ) {
                    Text("All conversation history is stored only in the on-device SwiftData database, within your device's App Sandbox.")
                    Text("No CloudKit sync, no upload to any server. Uninstalling the app completely erases all data.")
                }

                // Section: Third Party
                privacySection(
                    icon: "network",
                    title: "Third-Party Services",
                    color: .auroraAmber
                ) {
                    Text("Your conversation content is sent directly to your configured AI provider (e.g., OpenAI, Anthropic, DeepSeek, GLM).")
                    Text("Data security is governed by the respective provider's privacy policy. VoxAI does not act as an intermediary.")
                    Text("We recommend reviewing the privacy policy of your chosen provider to understand how they handle data.")
                }

                // Section: Permissions
                privacySection(
                    icon: "mic.fill",
                    title: "Permissions",
                    color: .auroraPink
                ) {
                    Text("Microphone: Used for recording voice input, activated only while pressing and holding the mic button.")
                    Text("Speech Recognition: Uses the system-level SFSpeechRecognizer for on-device speech-to-text.")
                    Text("All permissions can be revoked at any time in iOS Settings.")
                }

                // Footer
                VStack(spacing: Metrics.paddingS) {
                    Text("For privacy-related questions")
                        .font(.voxBodyMedium.weight(.semibold))
                        .foregroundStyle(.voxTextPrimary)

                    Link(destination: URL(string: "mailto:halohaotianwu@gmail.com")!) {
                        Text("halohaotianwu@gmail.com")
                            .font(.voxBodyMedium)
                            .foregroundStyle(.auroraCyan)
                            .underline()
                    }

                    Text("This policy was last updated in June 2025")
                        .font(.voxCaption)
                        .foregroundStyle(.voxTextTertiary)
                }
                .frame(maxWidth: .infinity)
                .padding(Metrics.paddingL)
                .glassBackground(cornerRadius: Metrics.cardRadius)
            }
            .padding(.horizontal, Metrics.padding)
            .padding(.bottom, Metrics.paddingXL)
        }
        .background(AuroraBackgroundPlaceholder())
        .navigationTitle("Privacy Policy")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Privacy Section Builder

    @ViewBuilder
    private func privacySection<Content: View>(
        icon: String,
        title: String,
        color: Color,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: Metrics.paddingS) {
            // Section header
            HStack(spacing: Metrics.paddingS) {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.15))
                        .frame(width: 32, height: 32)
                    Image(systemName: icon)
                        .font(.system(size: 14))
                        .foregroundStyle(color)
                }

                Text(title)
                    .font(.voxTitleMedium)
                    .foregroundStyle(.voxTextPrimary)
            }

            // Section content
            VStack(alignment: .leading, spacing: Metrics.paddingS) {
                content()
                    .font(.voxBodyMedium)
                    .foregroundStyle(.voxTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(Metrics.padding)
            .glassBackground(cornerRadius: Metrics.cardRadius)
        }
    }
}

#Preview {
    NavigationStack {
        PrivacyView()
    }
    .preferredColorScheme(.dark)
}
