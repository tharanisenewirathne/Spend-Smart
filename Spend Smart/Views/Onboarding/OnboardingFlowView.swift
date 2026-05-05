import SwiftUI

struct OnboardingFlowView: View {
    @Binding var hasCompletedOnboarding: Bool
    @State private var currentPage = 0

    var body: some View {
        ZStack {
            DesignSystem.Colors.background.ignoresSafeArea()

            if currentPage < 3 {
                OnboardingSlideView(
                    page: currentPage,
                    onNext: { currentPage += 1 },
                    onSkip: { currentPage = 3 }
                )
                .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
                .animation(.easeInOut(duration: 0.35), value: currentPage)
            } else {
                ProfileSetupView(hasCompletedOnboarding: $hasCompletedOnboarding)
                    .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)))
                    .animation(.easeInOut(duration: 0.35), value: currentPage)
            }
        }
    }
}

struct OnboardingSlideView: View {
    let page: Int
    let onNext: () -> Void
    let onSkip: () -> Void

    private var slides: [(icon: String, color: Color, title: String, subtitle: String)] {
        [
            ("chart.pie.fill",   DesignSystem.Colors.accent,   "Track Every Penny",    "Log income and expenses instantly — know exactly where your money goes."),
            ("chart.bar.fill",   Color(hex: "#3B82F6"),        "Visualise Spending",   "Beautiful charts reveal your habits. Set budgets per category and stay on track."),
            ("bell.badge.fill",  DesignSystem.Colors.warning,  "Smart Notifications",  "Get alerted when you're close to your budget before it's too late."),
        ]
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button("Skip", action: onSkip)
                    .font(DesignSystem.Typography.body())
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .padding()
            }

            Spacer()

            ZStack {
                Circle()
                    .fill(slides[page].color.opacity(0.15))
                    .frame(width: 160, height: 160)
                Image(systemName: slides[page].icon)
                    .font(.system(size: 72))
                    .foregroundStyle(slides[page].color)
            }

            Spacer().frame(height: 40)

            VStack(spacing: 12) {
                Text(slides[page].title)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                Text(slides[page].subtitle)
                    .font(DesignSystem.Typography.body())
                    .foregroundStyle(DesignSystem.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Spacer()

            HStack(spacing: 8) {
                ForEach(0..<3) { i in
                    Capsule()
                        .fill(i == page ? DesignSystem.Colors.accent : DesignSystem.Colors.surfaceElevated)
                        .frame(width: i == page ? 24 : 8, height: 8)
                        .animation(.easeInOut(duration: 0.25), value: page)
                }
            }

            Spacer().frame(height: 32)

            SSButton("Next", action: onNext)
                .padding(.horizontal, DesignSystem.Spacing.lg)
                .padding(.bottom, 48)
        }
    }
}
