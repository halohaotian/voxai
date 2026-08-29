// ChatScreen.swift — VoxAI 主聊天界面
// 顶部导航栏 + 消息列表 + 底部 ComposerBar
// 背景 AuroraBackground（isThinking 绑定等待状态）

import SwiftUI
import SwiftData

struct ChatScreen: View {
    let conversationID: UUID

    @EnvironmentObject var chatStore: ChatStore
    @EnvironmentObject var router: Router
    @EnvironmentObject var providerStore: ProviderStore
    @EnvironmentObject var settingsStore: SettingsStore

    @State private var inputText: String = ""
    @State private var composerMode: ComposerBar.ComposerMode = .text
    @State private var isWaiting: Bool = false
    @State private var partialTranscript: String = ""
    @State private var voiceError: String?
    @State private var currentlySpokenMessageID: UUID? = nil
    @State private var streamTask: Task<Void, Never>? = nil
    /// Incremented when wake word fires — drives VoiceButton's auto-start recording.
    @State private var voiceAutoStartToken: Int = 0

    /// Phase 4: voice send state machine — drives multi-modal confirm flow.
    @State private var voiceState: VoiceState = .idle
    enum VoiceState: Equatable {
        case idle
        case listening
        case confirming
    }

    // Services
    // AudioWaveformEngine 是 @MainActor ObservableObject，用 @StateObject
    @StateObject private var waveformEngine = AudioWaveformEngine()
    // SpeechSynthesizer 是 actor，用 @State（引用类型，SwiftUI 负责生命周期）
    @State private var speechSynthesizer = SpeechSynthesizer()
    // SpeechRecognizer 是 actor，用 @State
    @State private var speechRecognizer = SpeechRecognizer()
    // Phase: voice wake word listener (owns its own SpeechRecognizer)
    @StateObject private var wakeWordListener = WakeWordListener()

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var messages: [Message] {
        chatStore.messages(for: conversationID)
    }

    private var conversation: Conversation? {
        chatStore.conversations.first(where: { $0.id == conversationID })
    }

    var body: some View {
        ZStack {
            // 背景极光
            AuroraBackground(isThinking: isWaiting)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // 顶部导航
                topBar

                // 消息列表
                messageList

                // 底部输入
                bottomComposer
            }
        }
        .onAppear {
            wakeWordListener.onWake = {
                // Wake word detected — auto-switch to voice input mode AND auto-start
                // recording. No manual tap required.
                guard !isWaiting, composerMode == .text else { return }
                Haptics.tap()
                voiceAutoStartToken += 1
                withAnimation(.voxBouncy) {
                    composerMode = .voice
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .alert("Voice Input Error", isPresented: Binding(
            get: { voiceError != nil },
            set: { if !$0 { voiceError = nil } }
        )) {
            Button("OK") { voiceError = nil }
        } message: {
            Text(voiceError ?? "")
        }
        .task {
            // 启动时可请求语音权限
            #if DEBUG
            // Test hook: launch arg --auto-send triggers sendAIRequest if last msg is user.
            // Used for sim regression testing when the user message was pre-seeded via SQLite.
            if ProcessInfo.processInfo.arguments.contains("--auto-send") {
                if let last = messages.last, last.role == .user {
                    // Defer slightly to let the view fully settle.
                    try? await Task.sleep(nanoseconds: 300_000_000)
                    sendAIRequest()
                }
            }
            #endif
            // Start wake word listener if enabled
            startWakeWordListenerIfNeeded()
        }
        .onDisappear {
            streamTask?.cancel()
            Task { await speechSynthesizer.stop() }
            wakeWordListener.stop()
        }
        .onChange(of: composerMode) { _, newMode in
            // Pause wake listener when entering voice/confirming modes; resume when back to text.
            if newMode == .text && !isWaiting {
                resumeWakeWordListenerIfNeeded()
            } else {
                wakeWordListener.pause()
            }
        }
        .onChange(of: isWaiting) { _, waiting in
            // Pause during AI streaming; resume when idle.
            if waiting {
                wakeWordListener.pause()
            } else if composerMode == .text {
                resumeWakeWordListenerIfNeeded()
            }
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        let character = settingsStore.settings.selectedCharacter
        return HStack(spacing: Metrics.paddingS) {
            Button {
                Haptics.tap()
                router.pop()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.auroraMain)
            }
            .sensoryFeedback(.impact(weight: .light), trigger: inputText)

            // Character avatar — tap to open picker
            NavigationLink {
                CharacterPicker(selected: Binding(
                    get: { settingsStore.settings.selectedCharacter },
                    set: { settingsStore.settings.selectedCharacter = $0 }
                ))
            } label: {
                ZStack {
                    Circle()
                        .fill(LinearGradient(
                            colors: character.gradientColors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        .frame(width: 36, height: 36)
                        .shadow(color: (character.gradientColors.first ?? .clear).opacity(0.4), radius: 4)
                    Image(systemName: character.sfSymbolName)
                        .font(.system(size: 18))
                        .foregroundStyle(.white)
                }
            }
            .sensoryFeedback(.selection, trigger: settingsStore.settings.selectedCharacterRaw)

            VStack(alignment: .leading, spacing: 0) {
                Text(conversation?.title ?? "New Chat")
                    .font(.voxTitleMedium)
                    .foregroundStyle(Color.voxTextPrimary)
                    .lineLimit(1)
                if let provider = providerStore.active {
                    Text("\(character.displayName) · \(provider.displayName)")
                        .font(.voxCaption)
                        .foregroundStyle(Color.voxTextTertiary)
                } else {
                    Text(character.displayName)
                        .font(.voxCaption)
                        .foregroundStyle(Color.voxTextTertiary)
                }
            }

            Spacer()

            menuButton
        }
        .padding(.horizontal, Metrics.padding)
        .padding(.vertical, Metrics.paddingS)
        .background(.ultraThinMaterial)
    }

    // MARK: - Message List

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    if messages.isEmpty {
                        EmptyStateView(onStart: nil)
                            .padding(.top, Metrics.paddingXL)
                    } else {
                        ForEach(messages) { msg in
                            MessageBubbleView(
                                message: msg,
                                isBeingSpoken: currentlySpokenMessageID == msg.id,
                                onRetry: {
                                    retryLastMessage()
                                }
                            )
                            .id(msg.id)
                        }

                        // 底部留白
                        Color.clear.frame(height: Metrics.paddingL)
                    }
                }
            }
            .onChange(of: messages.count) { _, _ in
                if let last = messages.last {
                    withAnimation(reduceMotion ? nil : .voxSpring) {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
            .onChange(of: messages.last?.content) { _, _ in
                if let last = messages.last {
                    proxy.scrollTo(last.id, anchor: .bottom)
                }
            }
        }
    }

    // MARK: - Bottom Composer

    private var bottomComposer: some View {
        ComposerBar(
            text: $inputText,
            mode: $composerMode,
            onSend: {
                sendMessage()
            },
            isListening: composerMode == .voice,
            partialTranscript: partialTranscript,
            waveformEngine: waveformEngine,
            speechRecognizer: speechRecognizer,
            speechLocale: Locale(identifier: settingsStore.settings.speechLanguage),
            onTranscriptionComplete: { finalText in
                inputText = finalText
                // Phase 4: dispatch by SendConfirmMode
                switch settingsStore.settings.sendConfirmMode {
                case .autoSilence:
                    // Legacy behavior: send immediately on silence
                    composerMode = .text
                    voiceState = .idle
                    sendMessage()
                case .smart, .manual:
                    // Show confirm overlay; user can edit, send, cancel, or keep talking
                    voiceState = .confirming
                    composerMode = .confirming
                }
            },
            onTranscriptionPartial: { partial in
                partialTranscript = partial
            },
            onVoiceError: { errMsg in
                voiceError = errMsg
            },
            onConfirmSend: {
                // User confirmed send
                voiceState = .idle
                composerMode = .text
                sendMessage()
            },
            onConfirmCancel: {
                // User canceled — clear input and return to text mode
                inputText = ""
                partialTranscript = ""
                voiceState = .idle
                composerMode = .text
            },
            onConfirmKeepTalking: {
                // Append mode — return to voice listening, keep current text
                partialTranscript = inputText + " "
                voiceState = .listening
                composerMode = .voice
            },
            autoSendEnabled: settingsStore.settings.sendConfirmMode == .smart,
            silenceTimeoutSeconds: settingsStore.settings.silenceTimeoutSeconds,
            sendConfirmMode: settingsStore.settings.sendConfirmMode,
            voiceAutoStartToken: voiceAutoStartToken
        )
    }

    // MARK: - Menu

    private var menuButton: some View {
        Menu {
            Button {
                Haptics.tap()
                router.push(.settings)
            } label: {
                Label("Settings", systemImage: "gearshape.fill")
            }

            Button {
                Haptics.tap()
                router.push(.providerPicker)
            } label: {
                Label("Switch Provider", systemImage: "arrow.triangle.swap")
            }

            Divider()

            Button(role: .destructive) {
                Haptics.warning()
                deleteConversation()
            } label: {
                Label("Delete Conversation", systemImage: "trash.fill")
            }
        } label: {
            Image(systemName: "ellipsis.circle.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.auroraMain)
        }
        .sensoryFeedback(.selection, trigger: inputText)
        .accessibilityLabel("More actions")
    }

    // MARK: - Actions

    /// Begin wake word listening if enabled in settings and currently idle.
    private func startWakeWordListenerIfNeeded() {
        guard settingsStore.settings.voiceWakeEnabled,
              composerMode == .text,
              !isWaiting else { return }
        wakeWordListener.start(
            wakeWord: settingsStore.settings.wakeWord,
            locale: Locale(identifier: settingsStore.settings.speechLanguage)
        )
    }

    /// Resume wake word listening (after pause) if enabled.
    private func resumeWakeWordListenerIfNeeded() {
        guard settingsStore.settings.voiceWakeEnabled else { return }
        wakeWordListener.resume()
    }

    private func sendMessage() {
        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        // 创建用户消息
        let userMessage = Message(
            role: .user,
            content: trimmed,
            timestamp: Date(),
            status: .complete
        )
        try? chatStore.append(userMessage, to: conversationID)

        // 清空输入
        inputText = ""
        partialTranscript = ""

        // 如果是第一条消息，更新对话标题
        if let conv = conversation, conv.title == "New Chat" {
            try? chatStore.rename(conversationID: conversationID, to: String(trimmed.prefix(30)))
        }

        // 发送 AI 请求
        sendAIRequest()
    }

    private func sendAIRequest() {
        guard let provider = providerStore.active else { return }

        isWaiting = true

        // Snapshot conversation context BEFORE appending the pending placeholder.
        // Critical: the empty pending assistant message must NOT be sent to the LLM,
        // otherwise the model sees a trailing empty assistant turn and loses context.
        // Only complete, non-error messages form valid conversation memory.
        let character = settingsStore.settings.selectedCharacter
        let contextMessages = chatStore.messages(for: conversationID)
            .filter { msg in
                // Keep only complete, non-empty turns so the model has clean context.
                // Pending/streaming placeholders and error turns are excluded.
                guard msg.status != .error else { return false }
                guard msg.role != .system else { return true }
                // Exclude empty assistant placeholders (pending/streaming with no content yet)
                return !(msg.content.isEmpty && (msg.status == .pending || msg.status == .streaming))
            }
        let systemMessage = Message(role: .system, content: character.systemPrompt)
        let allMessages = [systemMessage] + contextMessages

        // 创建 assistant 占位消息（UI 用，不进入 LLM 上下文）
        let assistantMessage = Message(
            role: .assistant,
            content: "",
            timestamp: Date(),
            status: .pending
        )
        try? chatStore.append(assistantMessage, to: conversationID)

        let llmService = LLMService.shared

        // Phase 5b: streaming TTS — sentence buffer feeds AVSpeechSynthesizer queue.
        // Voice speaks in parallel with text streaming (ChatGPT Voice pattern).
        let useStreamingTTS = settingsStore.settings.autoSpeakResponseEnabled
        let streamingTTS: StreamingTTSEngine? = useStreamingTTS ? StreamingTTSEngine() : nil
        if let streamingTTS {
            let synth = speechSynthesizer
            let voiceID = character.voiceID
            let lang = character.speechLanguage
            streamingTTS.onSpeak = { sentence in
                synth.enqueue(text: sentence, voiceID: voiceID, language: lang)
            }
        }

        streamTask = Task {
            do {
                let stream = await llmService.stream(messages: allMessages, provider: provider)
                var firstChunk = true
                var content = ""
                var toolCalls: [ToolCall]? = nil

                for try await chunk in stream {
                    if Task.isCancelled { break }

                    await MainActor.run {
                        if firstChunk {
                            firstChunk = false
                            isWaiting = false
                            Haptics.tap()
                            currentlySpokenMessageID = assistantMessage.id
                        }

                        content += chunk.delta
                        if let tc = chunk.toolCalls {
                            toolCalls = tc
                        }

                        var updated = assistantMessage
                        updated.content = content
                        updated.status = .streaming
                        updated.toolCalls = toolCalls
                        try? chatStore.update(updated)

                        // Phase 5b: feed streaming TTS as chunks arrive
                        if let streamingTTS, !chunk.delta.isEmpty {
                            streamingTTS.feed(delta: chunk.delta)
                        }
                    }
                }

                await MainActor.run {
                    var finalMsg = assistantMessage
                    finalMsg.content = content
                    finalMsg.status = .complete
                    finalMsg.providerName = provider.displayName
                    finalMsg.toolCalls = toolCalls
                    try? chatStore.update(finalMsg)
                    Haptics.success()

                    // Phase 5b: flush any remaining sentence buffer
                    if let streamingTTS {
                        streamingTTS.flush()
                    }
                }

                // Tool-call loop: if the assistant emitted tool calls, execute them locally
                // and send a follow-up request so the model can produce its final answer.
                // This closes the gap where tool calls were surfaced but never acted upon.
                if let toolCalls, !toolCalls.isEmpty {
                    await MainActor.run {
                        isWaiting = true
                    }
                    await Self.executeToolsAndContinue(
                        toolCalls: toolCalls,
                        conversationID: conversationID,
                        assistantMessageID: assistantMessage.id,
                        provider: provider,
                        settingsStore: settingsStore,
                        chatStore: chatStore,
                        speechSynthesizer: speechSynthesizer,
                        currentlySpokenMessageID: $currentlySpokenMessageID,
                        isWaiting: $isWaiting,
                        streamTaskBinding: { self.streamTask = $0 }
                    )
                }
            } catch {
                await MainActor.run {
                    isWaiting = false
                    var errMsg = assistantMessage
                    errMsg.status = .error
                    errMsg.errorMessage = error.localizedDescription
                    try? chatStore.update(errMsg)
                    Haptics.error()

                    // Phase 5b: cancel streaming TTS on error
                    streamingTTS?.cancel()
                }
            }
        }
    }

    private func speakMessage(_ message: Message) {
        let character = settingsStore.settings.selectedCharacter
        currentlySpokenMessageID = message.id
        Task {
            await speechSynthesizer.speak(
                text: message.content,
                voiceID: character.voiceID,
                language: character.speechLanguage
            )
            await MainActor.run {
                currentlySpokenMessageID = nil
            }
        }
    }

    private func retryLastMessage() {
        // 重新请求 AI 回复
        sendAIRequest()
    }

    private func deleteConversation() {
        try? chatStore.delete(conversationID: conversationID)
        router.pop()
    }

    // MARK: - Tool Execution Loop

    /// Execute tool calls locally and stream the model's follow-up response.
    /// Uses a simplified "tool result as user message" format that both OpenAI and Anthropic
    /// models interpret correctly without needing provider-specific tool_result blocks.
    private static func executeToolsAndContinue(
        toolCalls: [ToolCall],
        conversationID: UUID,
        assistantMessageID: UUID,
        provider: APIProviderConfig,
        settingsStore: SettingsStore,
        chatStore: ChatStore,
        speechSynthesizer: SpeechSynthesizer,
        currentlySpokenMessageID: Binding<UUID?>,
        isWaiting: Binding<Bool>,
        streamTaskBinding: @escaping (Task<Void, Never>?) -> Void
    ) async {
        let toolExecutor = ToolExecutor()

        // Execute each tool and collect results
        var toolResultsText = ""
        var updatedToolCalls: [ToolCall] = []
        for var call in toolCalls {
            do {
                let result = try await toolExecutor.execute(call)
                call.result = result
                call.status = .success
                toolResultsText += "[Tool result: \(call.name.rawValue)(\(call.arguments)) → \(result)]\n"
            } catch {
                call.result = "Error: \(error.localizedDescription)"
                call.status = .failed
                toolResultsText += "[Tool error: \(call.name.rawValue) → \(error.localizedDescription)]\n"
            }
            updatedToolCalls.append(call)
        }

        // Update the assistant message with executed tool results
        await MainActor.run {
            if let updated = chatStore.messages(for: conversationID).first(where: { $0.id == assistantMessageID }) {
                var msg = updated
                msg.toolCalls = updatedToolCalls
                try? chatStore.update(msg)
            }
        }

        // Append a synthetic tool-result message so the LLM sees the outcome.
        // Using role=.user with explicit prefix because OpenAI/Anthropic protocols
        // require tool_call_id for the formal "tool" role, which we don't track.
        // A user-role message with the result is universally understood by GLM/OpenAI/Claude.
        let toolResultMessage = Message(
            role: .user,
            content: toolResultsText,
            timestamp: Date(),
            status: .complete
        )
        try? await MainActor.run {
            try? chatStore.append(toolResultMessage, to: conversationID)
        }

        // Build the new message list with system + full history (now includes tool result).
        // Filter out empty pending/streaming placeholders and error turns so the model
        // receives a clean conversation context.
        let character = await MainActor.run { settingsStore.settings.selectedCharacter }
        let conversationMessages = await MainActor.run {
            chatStore.messages(for: conversationID)
                .filter { msg in
                    guard msg.status != .error else { return false }
                    guard msg.role != .system else { return true }
                    return !(msg.content.isEmpty && (msg.status == .pending || msg.status == .streaming))
                }
        }
        let systemMessage = Message(role: .system, content: character.systemPrompt)
        let allMessages = [systemMessage] + conversationMessages
        let llmService = LLMService.shared

        // Streaming TTS for the follow-up
        let useStreamingTTS = await MainActor.run { settingsStore.settings.autoSpeakResponseEnabled }
        let streamingTTS: StreamingTTSEngine? = useStreamingTTS ? StreamingTTSEngine() : nil
        if let streamingTTS {
            let synth = speechSynthesizer
            let voiceID = character.voiceID
            let lang = character.speechLanguage
            streamingTTS.onSpeak = { sentence in
                synth.enqueue(text: sentence, voiceID: voiceID, language: lang)
            }
        }

        // Create a new assistant placeholder for the follow-up (UI only — not in LLM context,
        // because conversationMessages was already snapshotted above).
        let followUpMessage = Message(
            role: .assistant,
            content: "",
            timestamp: Date(),
            status: .pending
        )
        try? await MainActor.run {
            try? chatStore.append(followUpMessage, to: conversationID)
        }

        let task: Task<Void, Never> = Task {
            do {
                let stream = await llmService.stream(messages: allMessages, provider: provider)
                var firstChunk = true
                var content = ""

                for try await chunk in stream {
                    if Task.isCancelled { break }

                    await MainActor.run {
                        if firstChunk {
                            firstChunk = false
                            isWaiting.wrappedValue = false
                            Haptics.tap()
                            currentlySpokenMessageID.wrappedValue = followUpMessage.id
                        }

                        content += chunk.delta

                        var updated = followUpMessage
                        updated.content = content
                        updated.status = .streaming
                        try? chatStore.update(updated)

                        if let streamingTTS, !chunk.delta.isEmpty {
                            streamingTTS.feed(delta: chunk.delta)
                        }
                    }
                }

                await MainActor.run {
                    var finalMsg = followUpMessage
                    finalMsg.content = content
                    finalMsg.status = .complete
                    finalMsg.providerName = provider.displayName
                    try? chatStore.update(finalMsg)
                    Haptics.success()
                    streamingTTS?.flush()
                }
            } catch {
                await MainActor.run {
                    isWaiting.wrappedValue = false
                    var errMsg = followUpMessage
                    errMsg.status = .error
                    errMsg.errorMessage = error.localizedDescription
                    try? chatStore.update(errMsg)
                    Haptics.error()
                    streamingTTS?.cancel()
                }
            }
        }
        streamTaskBinding(task)
    }
}

#if DEBUG
// Preview depends on Models/Services/Persistence from Agents A/B.
// Uncomment after all agents complete.
#endif
