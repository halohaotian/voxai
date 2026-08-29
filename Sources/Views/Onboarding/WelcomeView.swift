// WelcomeView.swift — VoxAI Onboarding Welcome (Agent D)
// First-launch welcome screen with aurora background + brand hero.

import SwiftUI

struct WelcomeView: View {
    @EnvironmentObject var router: Router
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var logoAppeared = false

    var body: some View {
        ZStack {
            AuroraBackgroundPlaceholder()

            VStack(spacing: Metrics.paddingL) {
                Spacer()

                // Hero avatar with aurora gather animation
                AssistantAvatar(size: 120)
                    .scaleEffect(logoAppeared ? 1.0 : 0.3)
                    .opacity(logoAppeared ? 1.0 : 0.0)
                    .shadow(color: .auroraCyan.opacity(0.5), radius: 24)

                VStack(spacing: Metrics.paddingS) {
                    Text("VoxAI")
                        .font(.voxDisplayLarge)
                        .kerning(0.2)
                        .auroraGradientForeground()

                    Text("Voice · AI · Chat")
                        .font(.voxTitleMedium)
                        .foregroundStyle(.voxTextSecondary)
                }

                Spacer()

                // Privacy note
                Label {
                    Text("Your API Key is stored only in this device's Keychain and never uploaded to our servers")
                        .font(.voxCaption)
                        .foregroundStyle(.voxTextTertiary)
                        .multilineTextAlignment(.center)
                } icon: {
                    Image(systemName: "lock.shield.fill")
                        .foregroundStyle(.auroraTeal)
                }
                .padding(.horizontal, Metrics.paddingXL)

                // CTA
                Button {
                    Haptics.tap()
                    withAnimation(.voxGentle) {
                        router.setRoot(.apiKeySetup)
                    }
                } label: {
                    Text("Get Started")
                        .font(.voxBodyLarge.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: Metrics.mainCTAHeight)
                }
                .buttonStyle(.borderedProminent)
                .background(Color.clear)
                .background(
                    Capsule().fill(.auroraMain)
                )
                .padding(.horizontal, Metrics.paddingXL)
                .padding(.bottom, Metrics.paddingL)
                .sensoryFeedback(.impact(weight: .medium), trigger: logoAppeared)
            }
            .padding(.horizontal, Metrics.padding)
        }
        .onAppear {
            withAnimation(reduceMotion ? .none : .voxBouncy) {
                logoAppeared = true
            }
        }
    }
}

#Preview {
    WelcomeView()
        .environmentObject(Router())
        .preferredColorScheme(.dark)
}
