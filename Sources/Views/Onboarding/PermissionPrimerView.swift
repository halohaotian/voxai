// PermissionPrimerView.swift — VoxAI Permission Introduction (Agent D)
// Shown before first voice recording: explains mic + speech recognition.

import SwiftUI
import Speech
import AVFoundation

struct PermissionPrimerView: View {
    @EnvironmentObject var router: Router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var micAuthorized = false
    @State private var speechAuthorized = false
    @State private var isRequesting = false

    var body: some View {
        ZStack {
            AuroraBackgroundPlaceholder()

            VStack(spacing: Metrics.paddingL) {
                Spacer()

                // Icon hero
                ZStack {
                    Circle()
                        .fill(.auroraMain.opacity(0.15))
                        .frame(width: 120, height: 120)
                        .scaleEffect(isRequesting ? 1.1 : 1.0)
                        .animation(reduceMotion ? .none : .voxFlow, value: isRequesting)

                    Image(systemName: "mic.badge.waveform.fill")
                        .font(.system(size: 48, weight: .medium))
                        .foregroundStyle(.auroraMain)
                }

                VStack(spacing: Metrics.paddingS) {
                    Text("Enable Voice Permissions")
                        .font(.voxTitleLarge)
                        .kerning(0.2)

                    Text("VoxAI needs the following permissions to provide the voice conversation experience")
                        .font(.voxBodyMedium)
                        .foregroundStyle(.voxTextSecondary)
                        .multilineTextAlignment(.center)
                }

                // Permission rows
                VStack(spacing: Metrics.padding) {
                    permissionRow(
                        icon: "mic.fill",
                        title: "Microphone Access",
                        desc: "Used to record your voice input",
                        granted: micAuthorized
                    )

                    permissionRow(
                        icon: "waveform.badge.mic",
                        title: "Speech Recognition",
                        desc: "Converts your voice to text (processed locally by Apple)",
                        granted: speechAuthorized
                    )
                }
                .padding(Metrics.padding)
                .glassBackground(cornerRadius: Metrics.cardRadius)

                Spacer()

                // CTA
                Button {
                    Haptics.tap()
                    Task { await requestPermissions() }
                } label: {
                    HStack(spacing: Metrics.paddingS) {
                        if isRequesting {
                            ProgressView().tint(.white)
                        }
                        Text(isRequesting ? "Requesting..." : "Allow Permissions")
                            .font(.voxBodyLarge.weight(.semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: Metrics.mainCTAHeight)
                }
                .buttonStyle(.plain)
                .background(Capsule().fill(.auroraMain))
                .disabled(isRequesting)
                .padding(.horizontal, Metrics.paddingXL)
                .sensoryFeedback(.impact(weight: .medium), trigger: isRequesting)

                // Skip
                Button {
                    Haptics.tap()
                    router.pop()
                } label: {
                    Text("Maybe Later")
                        .font(.voxBodyMedium)
                        .foregroundStyle(.voxTextTertiary)
                }
                .padding(.bottom, Metrics.paddingL)
            }
            .padding(.horizontal, Metrics.padding)
        }
    }

    @ViewBuilder
    private func permissionRow(icon: String, title: String, desc: String, granted: Bool) -> some View {
        HStack(spacing: Metrics.padding) {
            ZStack {
                Circle()
                    .fill(granted ? Color.auroraTeal.opacity(0.2) : Color.auroraMid)
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundStyle(granted ? .auroraTeal : .auroraCyan)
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

            if granted {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.auroraTeal)
                    .font(.system(size: 20))
            }
        }
    }

    private func requestPermissions() async {
        isRequesting = true
        defer { isRequesting = false }

        // Request microphone permission (iOS 17 compatible)
        await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                micAuthorized = granted
                continuation.resume()
            }
        }

        // Request speech recognition permission
        let speechStatus = await withCheckedContinuation { (continuation: CheckedContinuation<SFSpeechRecognizerAuthorizationStatus, Never>) in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        speechAuthorized = (speechStatus == .authorized)

        if micAuthorized && speechAuthorized {
            Haptics.success()
            withAnimation(.voxGentle) {
                router.pop()
            }
        } else if micAuthorized || speechAuthorized {
            Haptics.warning()
        } else {
            Haptics.error()
        }
    }
}

#Preview {
    PermissionPrimerView()
        .environmentObject(Router())
        .preferredColorScheme(.dark)
}
