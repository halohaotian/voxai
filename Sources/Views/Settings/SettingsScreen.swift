// SettingsScreen.swift — VoxAI Settings Main Screen (Agent D)
// Grouped List: AI Providers, Voice, Appearance, Haptics, About.

import SwiftUI
import AVFoundation

struct SettingsScreen: View {
    @EnvironmentObject var providerStore: ProviderStore
    @EnvironmentObject var settingsStore: SettingsStore
    @EnvironmentObject var router: Router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var showAddProvider = false

    var body: some View {
        List {
            // MARK: - AI Provider Section
            Section {
                // Current active provider
                if let active = providerStore.active {
                    NavigationLink {
                        providerManagementList
                    } label: {
                        providerRow(active)
                    }
                } else {
                    // No provider — prompt to add
                    Button {
                        Haptics.tap()
                        showAddProvider = true
                    } label: {
                        Label("Add AI Provider", systemImage: "plus.circle.fill")
                            .foregroundStyle(.auroraCyan)
                    }
                }
            } header: {
                Text("AI Provider")
            }

            // MARK: - Voice Section
            Section {
                NavigationLink {
                    VoicePicker(
                        selectedVoiceID: Binding(
                            get: { settingsStore.settings.preferredVoiceID },
                            set: { settingsStore.settings.preferredVoiceID = $0 }
                        ),
                        speechLanguage: Binding(
                            get: { settingsStore.settings.speechLanguage },
                            set: { settingsStore.settings.speechLanguage = $0 }
                        )
                    )
                } label: {
                    Label {
                        VStack(alignment: .leading) {
                            Text("Voice")
                            Text(voiceDisplayName)
                                .font(.voxCaption)
                                .foregroundStyle(.voxTextTertiary)
                        }
                    } icon: {
                        Image(systemName: "speaker.wave.2.fill")
                    }
                    .foregroundStyle(.voxTextPrimary)
                }

                Picker("Recognition Language", selection: Binding(
                    get: { settingsStore.settings.speechLanguage },
                    set: { settingsStore.settings.speechLanguage = $0 }
                )) {
                    Text("Chinese").tag("zh-CN")
                    Text("English").tag("en-US")
                }
                .tint(.auroraCyan)

                Toggle(isOn: Binding(
                    get: { settingsStore.settings.autoSpeakResponseEnabled },
                    set: { newValue in
                        withAnimation(.voxBouncy) {
                            settingsStore.settings.autoSpeakResponseEnabled = newValue
                        }
                    }
                )) {
                    Label("Auto-Speak Responses", systemImage: "waveform.badge.mic")
                }
                .tint(.auroraTeal)

                // Phase 6: Voice Wake toggle
                Toggle(isOn: Binding(
                    get: { settingsStore.settings.voiceWakeEnabled },
                    set: { newValue in
                        withAnimation(.voxBouncy) {
                            settingsStore.settings.voiceWakeEnabled = newValue
                        }
                    }
                )) {
                    Label {
                        VStack(alignment: .leading) {
                            Text("Voice Wake")
                            Text("Say \"\(settingsStore.settings.wakeWord)\" to start")
                                .font(.voxCaption)
                                .foregroundStyle(.voxTextTertiary)
                        }
                    } icon: {
                        Image(systemName: "mic.badge.xmark")
                    }
                }
                .tint(.auroraTeal)

                // Phase 6: Send Confirm Mode picker
                NavigationLink {
                    SendConfirmModePicker(
                        selected: Binding(
                            get: { settingsStore.settings.sendConfirmMode },
                            set: { settingsStore.settings.sendConfirmMode = $0 }
                        ),
                        silenceTimeout: Binding(
                            get: { settingsStore.settings.silenceTimeoutSeconds },
                            set: { settingsStore.settings.silenceTimeoutSeconds = $0 }
                        )
                    )
                } label: {
                    Label {
                        HStack {
                            VStack(alignment: .leading) {
                                Text("Voice Send Mode")
                                Text(settingsStore.settings.sendConfirmMode.detail)
                                    .font(.voxCaption)
                                    .foregroundStyle(.voxTextTertiary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Text(settingsStore.settings.sendConfirmMode.displayName)
                                .font(.voxBodySmall)
                                .foregroundStyle(.voxTextTertiary)
                        }
                    } icon: {
                        Image(systemName: "waveform.and.person.filled")
                    }
                    .foregroundStyle(.voxTextPrimary)
                }
            } header: {
                Text("Voice")
            } footer: {
                Text("Voice Wake listens for \"\(settingsStore.settings.wakeWord)\" to start a conversation hands-free.")
            }

            // MARK: - Character Section
            Section {
                NavigationLink {
                    CharacterPicker(selected: Binding(
                        get: { settingsStore.settings.selectedCharacter },
                        set: { settingsStore.settings.selectedCharacter = $0 }
                    ))
                } label: {
                    HStack(spacing: Metrics.paddingS) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(
                                    colors: settingsStore.settings.selectedCharacter.gradientColors,
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ))
                                .frame(width: 32, height: 32)
                            Image(systemName: settingsStore.settings.selectedCharacter.sfSymbolName)
                                .font(.system(size: 16))
                                .foregroundStyle(.white)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Conversation Partner")
                            Text(settingsStore.settings.selectedCharacter.displayName)
                                .font(.voxBodySmall)
                                .foregroundStyle(.voxTextTertiary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.voxTextTertiary)
                    }
                    .foregroundStyle(.voxTextPrimary)
                    .padding(.vertical, Metrics.paddingXS)
                }
            } header: {
                Text("Character")
            }

            // MARK: - Appearance Section
            Section {
                NavigationLink {
                    AppearancePicker(selected: Binding(
                        get: { settingsStore.settings.appearance },
                        set: { settingsStore.settings.appearance = $0 }
                    ))
                } label: {
                    Label {
                        HStack {
                            Text("Appearance")
                            Spacer()
                            Text(settingsStore.settings.appearance.displayName)
                                .font(.voxBodySmall)
                                .foregroundStyle(.voxTextTertiary)
                        }
                    } icon: {
                        Image(systemName: "paintpalette.fill")
                    }
                    .foregroundStyle(.voxTextPrimary)
                }
            } header: {
                Text("Appearance")
            }

            // MARK: - Haptics Section
            Section {
                Toggle(isOn: Binding(
                    get: { settingsStore.settings.hapticFeedbackEnabled },
                    set: { newValue in
                        withAnimation(.voxBouncy) {
                            settingsStore.settings.hapticFeedbackEnabled = newValue
                        }
                    }
                )) {
                    Label("Haptic Feedback", systemImage: "hand.tap.fill")
                }
                .tint(.auroraTeal)
            } header: {
                Text("Interaction")
            }

            // MARK: - About Section
            Section {
                NavigationLink {
                    HelpScreen()
                } label: {
                    Label("Help & Tutorial", systemImage: "questionmark.circle.fill")
                        .foregroundStyle(.voxTextPrimary)
                }

                NavigationLink {
                    AboutScreen()
                } label: {
                    Label {
                        HStack {
                            Text("About VoxAI")
                            Spacer()
                            Text(appVersion)
                                .font(.voxBodySmall)
                                .foregroundStyle(.voxTextTertiary)
                        }
                    } icon: {
                        Image(systemName: "info.circle.fill")
                    }
                    .foregroundStyle(.voxTextPrimary)
                }

                NavigationLink {
                    PrivacyView()
                } label: {
                    Label("Privacy Policy", systemImage: "lock.shield.fill")
                        .foregroundStyle(.voxTextPrimary)
                }
            } header: {
                Text("About")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.auroraDeep)
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
        .listStyle(.insetGrouped)
        .sheet(isPresented: $showAddProvider) {
            AddProviderSheet()
        }
    }

    // MARK: - Provider Management Sub-view

    /// Wave 3 集成修复：补全 providerRow 视图（Agent D 漏写）
    @ViewBuilder
    private func providerRow(_ config: APIProviderConfig) -> some View {
        HStack(spacing: Metrics.padding) {
            ZStack {
                Circle()
                    .fill(.assistantAvatar)
                    .frame(width: 36, height: 36)
                Image(systemName: "sparkle")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(config.displayName.isEmpty ? config.provider.displayName : config.displayName)
                    .font(.voxBodyLarge.weight(.medium))
                    .foregroundStyle(.voxTextPrimary)
                Text("\(config.provider.displayName) · \(config.modelName)")
                    .font(.voxBodySmall)
                    .foregroundStyle(.voxTextSecondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.voxTextTertiary)
        }
        .padding(.vertical, Metrics.paddingXS)
    }

    private var providerManagementList: some View {
        List {
            if providerStore.providers.isEmpty {
                Text("No providers added yet")
                    .font(.voxBodyMedium)
                    .foregroundStyle(.voxTextTertiary)
            } else {
                ForEach(providerStore.providers) { config in
                    providerManagementRow(config)
                }
                .onDelete { indexSet in
                    Haptics.warning()
                    for index in indexSet {
                        let config = providerStore.providers[index]
                        Task {
                            try? await KeychainStore.shared.delete(ref: config.apiKeyRef)
                            try? providerStore.remove(config.id)
                        }
                    }
                }
            }

            Button {
                Haptics.tap()
                showAddProvider = true
            } label: {
                Label("Add New Provider", systemImage: "plus.circle.fill")
                    .foregroundStyle(.auroraCyan)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.auroraDeep)
        .navigationTitle("Manage Providers")
        .navigationBarTitleDisplayMode(.inline)
        .listStyle(.insetGrouped)
        .sheet(isPresented: $showAddProvider) {
            AddProviderSheet()
        }
    }

    @ViewBuilder
    private func providerManagementRow(_ config: APIProviderConfig) -> some View {
        let isActive = providerStore.activeProviderID == config.id

        HStack(spacing: Metrics.padding) {
            Circle()
                .fill(config.provider == .openai ? LinearGradient(colors: [.auroraTeal, .auroraCyan], startPoint: .top, endPoint: .bottom) :
                      config.provider == .anthropic ? LinearGradient(colors: [.auroraAmber, .auroraPink], startPoint: .top, endPoint: .bottom) :
                      config.provider == .deepseek ? LinearGradient(colors: [.auroraPurple, .auroraCyan], startPoint: .top, endPoint: .bottom) :
                      LinearGradient(colors: [.auroraPink, .auroraPurple], startPoint: .top, endPoint: .bottom))
                .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 2) {
                Text(config.displayName)
                    .font(.voxBodyMedium.weight(.semibold))
                Text("\(config.provider.displayName) · \(config.modelName)")
                    .font(.voxCaption)
                    .foregroundStyle(.voxTextSecondary)
            }

            Spacer()

            if isActive {
                Label("Active", systemImage: "checkmark.circle.fill")
                    .font(.voxCaption.weight(.medium))
                    .foregroundStyle(.auroraTeal)
                    .labelStyle(.iconOnly)
            }

            Button {
                Haptics.confirm()
                try? providerStore.setActive(config.id)
            } label: {
                Text(isActive ? "Current" : "Switch")
                    .font(.voxCaption.weight(.semibold))
                    .foregroundStyle(isActive ? .voxTextTertiary : .auroraCyan)
            }
            .buttonStyle(.plain)
            .disabled(isActive)
        }
        .padding(.vertical, Metrics.paddingXS)
    }

    // MARK: - Helpers

    private var voiceDisplayName: String {
        let voice = AVSpeechSynthesisVoice.speechVoices().first { $0.identifier == settingsStore.settings.preferredVoiceID }
        return voice?.name ?? "System Default"
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "v\(version) (\(build))"
    }
}

#Preview {
    NavigationStack {
        SettingsScreen()
    }
    .preferredColorScheme(.dark)
}
