// AboutScreen.swift — VoxAI About Page (Agent D)
// Brand identity, version, developer info, privacy link.

import SwiftUI

struct AboutScreen: View {
    @EnvironmentObject var router: Router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView {
            VStack(spacing: Metrics.paddingL) {
                // Logo + Brand
                VStack(spacing: Metrics.padding) {
                    AssistantAvatar(size: 100)
                        .shadow(color: .auroraCyan.opacity(0.5), radius: 20)

                    Text("VoxAI")
                        .font(.voxDisplayLarge)
                        .kerning(0.2)
                        .auroraGradientForeground()

                    Text("AI Voice Assistant")
                        .font(.voxBodyLarge)
                        .foregroundStyle(.voxTextSecondary)

                    // Version badge
                    Text(versionString)
                        .font(.voxCaption.weight(.medium))
                        .foregroundStyle(.voxTextTertiary)
                        .padding(.horizontal, Metrics.padding)
                        .padding(.vertical, Metrics.paddingXS)
                        .glassBackground(cornerRadius: Metrics.chipRadius)
                }
                .padding(.top, Metrics.paddingXL)

                // Description card
                VStack(spacing: Metrics.paddingS) {
                    Text("VoxAI is a BYOK (Bring Your Own API Key) AI voice assistant. Your conversations are sent directly to your chosen AI provider, with no intermediary servers.")
                        .font(.voxBodyMedium)
                        .foregroundStyle(.voxTextSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(Metrics.padding)
                .glassBackground(cornerRadius: Metrics.cardRadius)

                // Features list
                VStack(alignment: .leading, spacing: Metrics.paddingS) {
                    featureRow(icon: "mic.fill", title: "Voice Conversation", desc: "Hold the mic to speak, release to send")
                    featureRow(icon: "waveform", title: "Voice Replies", desc: "AI responses are read aloud with multiple voices")
                    featureRow(icon: "key.fill", title: "Bring Your Own API Key", desc: "Supports OpenAI / Anthropic / DeepSeek / GLM")
                    featureRow(icon: "lock.shield.fill", title: "Privacy First", desc: "All data stays on this device only")
                }
                .padding(Metrics.padding)
                .glassBackground(cornerRadius: Metrics.cardRadius)

                // Developer info
                VStack(spacing: Metrics.paddingS) {
                    Label {
                        Text("Developer")
                            .font(.voxCaption.weight(.medium))
                            .foregroundStyle(.voxTextTertiary)
                    } icon: {
                        Image(systemName: "person.crop.circle.fill")
                            .foregroundStyle(.auroraPurple)
                    }

                    Link(destination: URL(string: "mailto:halohaotianwu@gmail.com")!) {
                        Text("halohaotianwu@gmail.com")
                            .font(.voxBodyMedium)
                            .foregroundStyle(.auroraCyan)
                            .underline()
                    }

                    Text("Made with care in China")
                        .font(.voxCaption)
                        .foregroundStyle(.voxTextTertiary)
                }
                .padding(Metrics.paddingL)

                // Links
                VStack(spacing: Metrics.paddingS) {
                    NavigationLink {
                        PrivacyView()
                    } label: {
                        HStack {
                            Image(systemName: "lock.shield.fill")
                                .foregroundStyle(.auroraTeal)
                            Text("Privacy Policy")
                                .foregroundStyle(.voxTextPrimary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.voxCaption)
                                .foregroundStyle(.voxTextTertiary)
                        }
                        .padding(Metrics.padding)
                        .glassBackground(cornerRadius: Metrics.cardRadius)
                    }
                    .buttonStyle(.plain)
                    .sensoryFeedback(.impact(weight: .light), trigger: UUID())
                }
                .padding(.horizontal, Metrics.paddingS)
                .padding(.bottom, Metrics.paddingXL)
            }
            .padding(.horizontal, Metrics.padding)
        }
        .background(AuroraBackgroundPlaceholder())
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Components

    @ViewBuilder
    private func featureRow(icon: String, title: String, desc: String) -> some View {
        HStack(spacing: Metrics.padding) {
            ZStack {
                Circle()
                    .fill(Color.auroraMid)
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundStyle(.auroraCyan)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.voxBodyMedium.weight(.semibold))
                    .foregroundStyle(.voxTextPrimary)
                Text(desc)
                    .font(.voxCaption)
                    .foregroundStyle(.voxTextSecondary)
            }

            Spacer()
        }
    }

    // MARK: - Version

    private var versionString: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "v\(version) (\(build))"
    }
}

#Preview {
    NavigationStack {
        AboutScreen()
    }
    .preferredColorScheme(.dark)
}
